namespace CarsService.Api.Auth;

/// <summary>The 3 kinds of users (DefineRoles).</summary>
public enum UserRole
{
    Customer,
    Provider,
    Admin
}

/// <summary>Role names as they are written inside the token.</summary>
public static class Roles
{
    public const string Customer = nameof(UserRole.Customer);
    public const string Provider = nameof(UserRole.Provider);
    public const string Admin = nameof(UserRole.Admin);
}

/// <summary>
/// Who may call an endpoint. Use on a controller or an action:
///   [Authorize(Policy = Policies.Admin)]
/// </summary>
public static class Policies
{
    public const string Admin = "AdminOnly";
    public const string Customer = "CustomerOnly";
    public const string Provider = "ProviderOnly";
    public const string CustomerOrProvider = "CustomerOrProvider";

    /// <summary>
    /// A store owner whose store is Approved right now (checked in the database on every call).
    /// Use it on store-owner actions that only a working store may do (bookings, services, ...).
    /// Pending / Rejected / Suspended stores get 403 with a clear message.
    /// </summary>
    public const string ApprovedProvider = "ApprovedProvider";
}

/// <summary>Names of the values stored inside the token.</summary>
public static class AppClaims
{
    public const string Id = "sub";
    public const string Role = "role";
    public const string Name = "name";
    public const string Email = "email";
}
