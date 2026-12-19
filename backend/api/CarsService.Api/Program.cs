using CarsService.Api.Admin;
using CarsService.Api.Ai;
using CarsService.Api.Auth;
using CarsService.Api.Chat;
using CarsService.Api.Customer;
using CarsService.Api.Data;
using CarsService.Api.Notifications;
using CarsService.Api.Provider;

var builder = WebApplication.CreateBuilder(args);

// SQL columns like customer_name fill C# properties like CustomerName
Dapper.DefaultTypeMap.MatchNamesWithUnderscores = true;

builder.Services.AddControllers();
builder.Services.AddSignalR();
builder.Services.AddHttpContextAccessor();

// Database
builder.Services.AddSingleton<IDbConnectionFactory, SqlConnectionFactory>();
builder.Services.AddScoped<CustomerDb>();
builder.Services.AddScoped<CustomerOperationsDb>();
builder.Services.AddScoped<SqlExecutor>();
// Sign-in and permissions: JWT, roles, test users, password hashing (Auth/AuthSetup.cs)
builder.AddAppAuth();

// Admin (Person 4)
builder.Services.AddScoped<AdminDb>();

// Store owner (ProviderController)
builder.Services.AddScoped<ProviderDb>();

// Chat
builder.Services.AddScoped<ChatRepository>();
builder.Services.AddScoped<ChatService>();

// AI: "Ai:Provider" in appsettings.json chooses the company (OpenRouter or Gemini)
builder.Services.Configure<AiOptions>(builder.Configuration.GetSection(AiOptions.SectionName));
builder.Services.Configure<OpenRouterOptions>(builder.Configuration.GetSection(OpenRouterOptions.SectionName));
var aiProvider = builder.Configuration["Ai:Provider"] ?? "OpenRouter";
if (aiProvider.Equals("Gemini", StringComparison.OrdinalIgnoreCase))
    builder.Services.AddHttpClient<IAiClient, GeminiClient>();
else
    builder.Services.AddHttpClient<IAiClient, OpenRouterClient>();
builder.Services.AddScoped<ReplyAssistant>();
builder.Services.AddSingleton<AutoReplyQueue>();
builder.Services.AddHostedService<AutoReplyWorker>();

// Notifications: sends new ones live to /hubs/notifications
builder.Services.AddHostedService<NotificationPushWorker>();

// Let the React app (Vite dev server) call this API
var origins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>()
              ?? new[] { "http://localhost:5173" };
builder.Services.AddCors(options => options.AddPolicy("frontend", policy => policy
    .WithOrigins(origins)
    .AllowAnyHeader()
    .AllowAnyMethod()
    .AllowCredentials()));

var app = builder.Build();

// Any unexpected error (for example the database is not running) comes back as
// JSON { "message": "..." }, the same shape the front end reads for other errors.
app.UseExceptionHandler(errorApp => errorApp.Run(async context =>
{
    var error = context.Features.Get<Microsoft.AspNetCore.Diagnostics.IExceptionHandlerFeature>()?.Error;
    var isDev = app.Environment.IsDevelopment();

    // The error page clears the CORS headers; put them back so the browser can read the error
    var origin = context.Request.Headers.Origin.ToString();
    if (origins.Contains(origin))
    {
        context.Response.Headers.AccessControlAllowOrigin = origin;
        context.Response.Headers.AccessControlAllowCredentials = "true";
    }

    if (error is UnauthorizedAccessException)
    {
        context.Response.StatusCode = StatusCodes.Status401Unauthorized;
        await context.Response.WriteAsJsonAsync(new { message = AuthResponses.NotSignedIn });
        return;
    }

    context.Response.StatusCode = StatusCodes.Status500InternalServerError;
    await context.Response.WriteAsJsonAsync(new
    {
        message = isDev && error is not null
            ? $"Server error: {error.Message}"
            : "Something went wrong on the server."
    });
}));

app.UseCors("frontend");

// Serves wwwroot/chat-test.html (a simple page to try the chat in two tabs)
app.UseStaticFiles();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapHub<ChatHub>("/hubs/chat");
app.MapHub<NotificationsHub>("/hubs/notifications");
app.MapGet("/", () => "Cars Service API is running.");

app.Run();
