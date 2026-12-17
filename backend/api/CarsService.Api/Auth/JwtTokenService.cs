using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace CarsService.Api.Auth;

/// <summary>Settings from the "Jwt" section. The key comes from user-secrets (run-api.bat makes it).</summary>
public sealed class JwtOptions
{
    public const string SectionName = "Jwt";

    public string Issuer { get; set; } = "cars-service-api";
    public string Audience { get; set; } = "cars-service-app";

    /// <summary>How long a token stays valid (the plan says 60 minutes).</summary>
    public int ExpiresMinutes { get; set; } = 60;

    /// <summary>Secret used to sign tokens. At least 32 characters. Never put it in appsettings.json.</summary>
    public string Key { get; set; } = "";
}

/// <summary>The signing key, made once at startup (Program.cs).</summary>
public sealed record JwtSigningKey(SecurityKey Key);

public sealed record TokenResult(string Token, DateTime ExpiresAt);

/// <summary>GenerateJwtToken: makes the token every login (customer, store owner, admin) returns.</summary>
public interface IJwtTokenService
{
    TokenResult CreateToken(UserRole role, int userId, string name, string? email = null);
}

public sealed class JwtTokenService : IJwtTokenService
{
    private readonly JwtOptions _options;
    private readonly JwtSigningKey _key;
    private readonly JsonWebTokenHandler _handler = new();

    public JwtTokenService(IOptions<JwtOptions> options, JwtSigningKey key)
    {
        _options = options.Value;
        _key = key;
    }

    public TokenResult CreateToken(UserRole role, int userId, string name, string? email = null)
    {
        var expiresAt = DateTime.UtcNow.AddMinutes(_options.ExpiresMinutes);

        var claims = new Dictionary<string, object>
        {
            [AppClaims.Id] = userId.ToString(),
            [AppClaims.Role] = role.ToString(),
            [AppClaims.Name] = name
        };
        if (!string.IsNullOrWhiteSpace(email))
            claims[AppClaims.Email] = email;

        var token = _handler.CreateToken(new SecurityTokenDescriptor
        {
            Issuer = _options.Issuer,
            Audience = _options.Audience,
            Expires = expiresAt,
            Claims = claims,
            SigningCredentials = new SigningCredentials(_key.Key, SecurityAlgorithms.HmacSha256)
        });

        return new TokenResult(token, expiresAt);
    }
}
