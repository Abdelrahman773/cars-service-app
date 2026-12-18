using Microsoft.AspNetCore.Authorization;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;

namespace CarsService.Api.Auth;

/// <summary>
/// Everything about sign-in and permissions, added to Program.cs with one line:
///   builder.AddAppAuth();
/// - JwtAuthenticationMiddleware: reads "Authorization: Bearer <token>" on every request
///   (SignalR sends it as ?access_token=...)
/// - Roles and policies (Admin, Customer, Provider, CustomerOrProvider)
/// - Same JSON answer for 401 / 403
/// - Fixed test users while login is not ready ("Auth:UseFixedTestUsers")
/// </summary>
public static class AuthSetup
{
    private const string SmartScheme = "BearerOrTestUsers";

    public static WebApplicationBuilder AddAppAuth(this WebApplicationBuilder builder)
    {
        var jwt = builder.Configuration.GetSection(JwtOptions.SectionName).Get<JwtOptions>() ?? new JwtOptions();
        var signingKey = CreateSigningKey(jwt.Key, builder.Environment);
        var useTestUsers = builder.Configuration.GetValue<bool>("Auth:UseFixedTestUsers");

        builder.Services.Configure<JwtOptions>(builder.Configuration.GetSection(JwtOptions.SectionName));
        builder.Services.AddSingleton(new JwtSigningKey(signingKey));
        builder.Services.AddSingleton<IJwtTokenService, JwtTokenService>();
        builder.Services.AddSingleton<IPasswordHasher, BcryptPasswordHasher>();
        builder.Services.AddScoped<ICurrentUserService, CurrentUserService>();

        builder.Services
            .AddAuthentication(SmartScheme)
            // A request with a token goes to JWT; without a token it goes to the test users (if turned on)
            .AddPolicyScheme(SmartScheme, "Bearer token or test users", options =>
            {
                options.ForwardDefaultSelector = context =>
                {
                    var hasBearer = context.Request.Headers.Authorization.ToString()
                        .StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase);
                    var hasHubToken = context.Request.Path.StartsWithSegments("/hubs")
                                      && context.Request.Query.ContainsKey("access_token");

                    return hasBearer || hasHubToken || !useTestUsers
                        ? JwtBearerDefaults.AuthenticationScheme
                        : TestUsersAuthHandler.SchemeName;
                };
            })
            .AddJwtBearer(options =>
            {
                options.MapInboundClaims = false;
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidIssuer = jwt.Issuer,
                    ValidateAudience = true,
                    ValidAudience = jwt.Audience,
                    ValidateIssuerSigningKey = true,
                    IssuerSigningKey = signingKey,
                    ValidateLifetime = true,
                    ClockSkew = TimeSpan.FromMinutes(1),
                    NameClaimType = AppClaims.Name,
                    RoleClaimType = AppClaims.Role
                };
                options.Events = new JwtBearerEvents
                {
                    // SignalR cannot send headers from the browser, so it sends ?access_token=
                    OnMessageReceived = context =>
                    {
                        var token = context.Request.Query["access_token"].ToString();
                        if (!string.IsNullOrEmpty(token) && context.HttpContext.Request.Path.StartsWithSegments("/hubs"))
                            context.Token = token;
                        return Task.CompletedTask;
                    },
                    OnChallenge = async context =>
                    {
                        context.HandleResponse();
                        await AuthResponses.WriteAsync(context.Response, StatusCodes.Status401Unauthorized, AuthResponses.NotSignedIn);
                    },
                    OnForbidden = context =>
                        AuthResponses.WriteAsync(context.Response, StatusCodes.Status403Forbidden, AuthResponses.Forbidden)
                };
            })
            .AddScheme<AuthenticationSchemeOptions, TestUsersAuthHandler>(TestUsersAuthHandler.SchemeName, _ => { });

        builder.Services.AddAuthorization(options =>
        {
            options.AddPolicy(Policies.Admin, p => p.RequireRole(Roles.Admin));
            options.AddPolicy(Policies.Customer, p => p.RequireRole(Roles.Customer));
            options.AddPolicy(Policies.Provider, p => p.RequireRole(Roles.Provider));
            options.AddPolicy(Policies.CustomerOrProvider, p => p.RequireRole(Roles.Customer, Roles.Provider));
            options.AddPolicy(Policies.ApprovedProvider, p => p
                .RequireRole(Roles.Provider)
                .AddRequirements(new ApprovedProviderRequirement()));
        });
        builder.Services.AddScoped<IAuthorizationHandler, ApprovedProviderHandler>();
        builder.Services.AddSingleton<IAuthorizationMiddlewareResultHandler, StoreNotApprovedResultHandler>();
        builder.Services.AddScoped<ProviderAccountDb>();

        return builder;
    }

    private static SecurityKey CreateSigningKey(string? keyText, IWebHostEnvironment environment)
    {
        if (string.IsNullOrWhiteSpace(keyText))
        {
            if (!environment.IsDevelopment())
                throw new InvalidOperationException("Jwt:Key is missing. Set it with: dotnet user-secrets set \"Jwt:Key\" \"...\"");

            // Development without a saved key: a random key for this run only
            // (tokens stop working after a restart). run-api.bat saves a permanent one.
            keyText = Convert.ToBase64String(RandomNumberGenerator.GetBytes(48));
        }

        var bytes = Encoding.UTF8.GetBytes(keyText);
        if (bytes.Length < 32)
            throw new InvalidOperationException("Jwt:Key must be at least 32 characters.");

        return new SymmetricSecurityKey(bytes);
    }
}
