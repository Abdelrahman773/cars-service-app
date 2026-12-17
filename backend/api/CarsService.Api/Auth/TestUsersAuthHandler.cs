using System.Security.Claims;
using System.Text.Encodings.Web;
using Microsoft.AspNetCore.Authentication;
using Microsoft.Extensions.Options;

namespace CarsService.Api.Auth;

/// <summary>
/// TEMPORARY fixed users for testing, while Register / Login is not finished.
/// Used only when "Auth:UseFixedTestUsers" is true AND the request has no token.
///   default                       -> Customer 1 (Ahmed Hassan)
///   header X-Test-As: provider    -> Store 1   (QuickFix Auto Care)
///   header X-Test-As: admin       -> Admin 1   (Hossam Farouk, super admin)
///   (SignalR: ?as=provider in the hub URL)
/// When login is ready: set "Auth:UseFixedTestUsers" to false. Nothing else changes.
/// </summary>
public sealed class TestUsersAuthHandler : AuthenticationHandler<AuthenticationSchemeOptions>
{
    public const string SchemeName = "TestUsers";

    public const int FixedCustomerId = 1;
    public const int FixedProviderId = 1;
    public const int FixedAdminId = 1;

    public TestUsersAuthHandler(
        IOptionsMonitor<AuthenticationSchemeOptions> options,
        ILoggerFactory logger,
        UrlEncoder encoder)
        : base(options, logger, encoder)
    {
    }

    protected override Task<AuthenticateResult> HandleAuthenticateAsync()
    {
        var actAs = Request.Headers["X-Test-As"].FirstOrDefault()
                    ?? Request.Query["as"].FirstOrDefault();

        var (role, id, name) = actAs?.Trim().ToLowerInvariant() switch
        {
            "provider" => (UserRole.Provider, FixedProviderId, "QuickFix Auto Care (test)"),
            "admin" => (UserRole.Admin, FixedAdminId, "Hossam Farouk (test)"),
            _ => (UserRole.Customer, FixedCustomerId, "Ahmed Hassan (test)")
        };

        var identity = new ClaimsIdentity(
            new[]
            {
                new Claim(AppClaims.Id, id.ToString()),
                new Claim(AppClaims.Role, role.ToString()),
                new Claim(AppClaims.Name, name)
            },
            SchemeName,
            AppClaims.Name,
            AppClaims.Role);

        var ticket = new AuthenticationTicket(new ClaimsPrincipal(identity), SchemeName);
        return Task.FromResult(AuthenticateResult.Success(ticket));
    }

    protected override Task HandleChallengeAsync(AuthenticationProperties properties) =>
        AuthResponses.WriteAsync(Response, StatusCodes.Status401Unauthorized, AuthResponses.NotSignedIn);

    protected override Task HandleForbiddenAsync(AuthenticationProperties properties) =>
        AuthResponses.WriteAsync(Response, StatusCodes.Status403Forbidden, AuthResponses.Forbidden);
}
