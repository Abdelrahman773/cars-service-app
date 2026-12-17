using System.Security.Claims;

namespace CarsService.Api.Auth;

/// <summary>The signed-in user who is calling the API (read from the token).</summary>
public sealed record CurrentUser(UserRole Role, int Id, string? Name = null)
{
    /// <summary>The value the SQL procedures expect: 'Customer', 'Provider' or 'Admin'.</summary>
    public string SqlUserType => Role.ToString();

    public bool IsAdmin => Role == UserRole.Admin;

    /// <summary>
    /// CheckResourceOwnership: true when this user is the owner of the data.
    /// Example: if (!me.IsOwner(UserRole.Customer, vehicle.CustomerId)) return Forbid();
    /// </summary>
    public bool IsOwner(UserRole ownerRole, int ownerId) => Role == ownerRole && Id == ownerId;

    /// <summary>The owner or any admin.</summary>
    public bool IsOwnerOrAdmin(UserRole ownerRole, int ownerId) => IsAdmin || IsOwner(ownerRole, ownerId);
}

public interface ICurrentUserService
{
    /// <summary>The caller. Throws UnauthorizedAccessException (sent back as 401) if nobody is signed in.</summary>
    CurrentUser Get();
}

public sealed class CurrentUserService : ICurrentUserService
{
    private readonly IHttpContextAccessor _http;

    public CurrentUserService(IHttpContextAccessor http) => _http = http;

    public CurrentUser Get() => From(_http.HttpContext?.User);

    /// <summary>
    /// Reads the user from the token claims (sub, role, name).
    /// The token comes from the real login (JWT) or, while testing, from the fixed
    /// test users (see TestUsersAuthHandler and "Auth:UseFixedTestUsers").
    /// </summary>
    public static CurrentUser From(ClaimsPrincipal? user)
    {
        if (user?.Identity?.IsAuthenticated != true)
            throw new UnauthorizedAccessException("You are not signed in.");

        var id = user.FindFirst(AppClaims.Id)?.Value;
        var role = user.FindFirst(AppClaims.Role)?.Value;

        if (!int.TryParse(id, out var userId) || !Enum.TryParse<UserRole>(role, ignoreCase: true, out var parsedRole))
            throw new UnauthorizedAccessException("The sign-in token is not valid.");

        return new CurrentUser(parsedRole, userId, user.FindFirst(AppClaims.Name)?.Value);
    }
}
