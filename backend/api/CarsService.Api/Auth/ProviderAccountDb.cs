using System.Data;
using CarsService.Api.Data;
using Dapper;

namespace CarsService.Api.Auth;

/// <summary>Store owner sign-up / login data (procedures in admin_part.sql 7c and the store owner file).</summary>
public sealed class ProviderAccountDb
{
    private readonly IDbConnectionFactory _db;

    public ProviderAccountDb(IDbConnectionFactory db) => _db = db;

    /// <summary>usp_StoreOwner_Register. Gives back (ok, reason, providerId). reason: PENDING_APPROVAL / EMAIL_TAKEN / UNKNOWN_CATEGORY</summary>
    public async Task<(bool Ok, string Reason, int? ProviderId)> RegisterAsync(
        string serviceName, string email, string passwordHash, string phone, string address, int categoryId, string? description)
    {
        using var conn = _db.Create();
        var row = await conn.QuerySingleAsync<RegisterRow>("dbo.usp_StoreOwner_Register", new
        {
            service_name = serviceName,
            email,
            password_hash = passwordHash,
            phone_number = phone,
            service_address = address,
            category_id = categoryId,
            description
        }, commandType: CommandType.StoredProcedure);

        return (row.Success, row.Reason ?? "", row.ProviderId);
    }

    public async Task<ProviderLoginInfo?> GetLoginInfoAsync(string email)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<ProviderLoginInfo>(
            "dbo.usp_StoreOwner_GetLoginInfo", new { email }, commandType: CommandType.StoredProcedure);
    }

    /// <summary>Clears the wrong-password counter (success) or adds one (and locks at 5). Gives back locked_until.</summary>
    public async Task<DateTime?> RecordLoginResultAsync(int providerId, bool success)
    {
        using var conn = _db.Create();
        var row = await conn.QuerySingleAsync<LockRow>("dbo.usp_StoreOwner_RecordLoginResult",
            new { provider_id = providerId, success }, commandType: CommandType.StoredProcedure);
        return row.LockedUntil;
    }

    public async Task<ProviderStatus?> GetStatusAsync(int providerId)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<ProviderStatus>(
            "dbo.usp_StoreOwner_GetStatus", new { provider_id = providerId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<IEnumerable<StoreCategory>> ListCategoriesAsync()
    {
        using var conn = _db.Create();
        return await conn.QueryAsync<StoreCategory>("dbo.usp_StoreOwner_ListCategories", commandType: CommandType.StoredProcedure);
    }

    private sealed class RegisterRow
    {
        public bool Success { get; set; }
        public string? Reason { get; set; }
        public int? ProviderId { get; set; }
    }

    private sealed class LockRow
    {
        public int FailedLoginAttempts { get; set; }
        public DateTime? LockedUntil { get; set; }
    }
}

public sealed class ProviderLoginInfo
{
    public int ProviderId { get; set; }
    public string ServiceName { get; set; } = "";
    public string Email { get; set; } = "";
    public string? PasswordHash { get; set; }
    public string ApprovalStatus { get; set; } = "";
    public string? RejectionReason { get; set; }
    public string? SuspensionReason { get; set; }
    public int FailedLoginAttempts { get; set; }
    public DateTime? LockedUntil { get; set; }
}

public sealed class ProviderStatus
{
    public int ProviderId { get; set; }
    public string ServiceName { get; set; } = "";
    public string ApprovalStatus { get; set; } = "";
    public string? RejectionReason { get; set; }
    public string? SuspensionReason { get; set; }
    public DateTime? ApprovedAt { get; set; }
    public DateTime? SuspendedAt { get; set; }
}

public sealed class StoreCategory
{
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = "";
}
