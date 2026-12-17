namespace CarsService.Api.Admin;

// What the front end sends to the admin endpoints (JSON, camelCase).

public sealed record LoginRequest(string Email, string Password);

public sealed record CreateAdminRequest(string AdminName, string Email, string Password, bool IsSuperAdmin = false);

public sealed record UpdateAdminRequest(string AdminName, string Email);

public sealed record SetActiveRequest(bool IsActive);

public sealed record ReasonRequest(string? Reason);

public sealed record RecordContactRequest(int CustomerId);

public sealed record SetCommissionRateRequest(decimal RatePercent, string? Note);

/// <summary>Status: "Open" or "In Review". To close a complaint use the resolve endpoint.</summary>
public sealed record ComplaintStatusRequest(string Status);

public sealed record ResolveComplaintRequest(string ResolutionNote);
