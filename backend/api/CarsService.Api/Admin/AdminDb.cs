using System.Data;
using System.Text;
using CarsService.Api.Data;
using Dapper;

namespace CarsService.Api.Admin;

/// <summary>
/// Result of one admin procedure:
/// Ok + Data, or not Ok + Reason (the "reason" the procedure returned, like NOT_ALLOWED).
/// </summary>
public sealed record DbOutcome(bool Ok, string? Reason, object? Data)
{
    public static DbOutcome Success(object? data) => new(true, null, data);
    public static DbOutcome Fail(string reason) => new(false, reason, null);
}

/// <summary>One result set of a procedure that returns several (reports, dashboard).</summary>
public sealed record ResultSet(string Name, bool SingleRow = false);

/// <summary>
/// Calls the admin procedures and views of DATABASE.sql (Part 3).
/// Rows come back as JSON objects with camelCase names (customer_id -> customerId),
/// so the front end gets the same names as the SQL columns.
/// </summary>
public sealed class AdminDb
{
    private readonly IDbConnectionFactory _db;

    public AdminDb(IDbConnectionFactory db) => _db = db;

    /// <summary>A procedure that returns a list of rows.</summary>
    public async Task<DbOutcome> ListAsync(string procedure, object parameters)
    {
        using var conn = _db.Create();
        var rows = ToCamelRows(await conn.QueryAsync(procedure, parameters, commandType: CommandType.StoredProcedure));
        return FailureIn(rows) is string reason ? DbOutcome.Fail(reason) : DbOutcome.Success(rows);
    }

    /// <summary>A procedure that returns one row (an action result or one record).</summary>
    public async Task<DbOutcome> RowAsync(string procedure, object parameters)
    {
        using var conn = _db.Create();
        var rows = ToCamelRows(await conn.QueryAsync(procedure, parameters, commandType: CommandType.StoredProcedure));
        if (rows.Count == 0) return DbOutcome.Fail("NOT_FOUND");
        return FailureIn(rows) is string reason ? DbOutcome.Fail(reason) : DbOutcome.Success(rows[0]);
    }

    /// <summary>A procedure that returns several result sets, given names in order.</summary>
    public async Task<DbOutcome> SetsAsync(string procedure, object parameters, params ResultSet[] sets)
    {
        using var conn = _db.Create();
        using var grid = await conn.QueryMultipleAsync(procedure, parameters, commandType: CommandType.StoredProcedure);

        var result = new Dictionary<string, object?>();
        for (var i = 0; i < sets.Length && !grid.IsConsumed; i++)
        {
            var rows = ToCamelRows(await grid.ReadAsync());
            if (i == 0 && FailureIn(rows) is string reason)
                return DbOutcome.Fail(reason);

            result[sets[i].Name] = sets[i].SingleRow ? rows.FirstOrDefault() : rows;
        }
        return DbOutcome.Success(result);
    }

    /// <summary>A dashboard view (all rows).</summary>
    public async Task<List<Dictionary<string, object?>>> ViewAsync(AdminView view)
    {
        using var conn = _db.Create();
        // the view name comes from the enum below, never from the user
        return ToCamelRows(await conn.QueryAsync($"SELECT * FROM dbo.{view}"));
    }

    /// <summary>For the admin login: the stored hash is checked in C# with BCrypt.</summary>
    /// <summary>The store's current approval_status (Pending / Approved / Rejected / Suspended), or null if not found.</summary>
    public async Task<string?> GetProviderStatusAsync(int providerId)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<string>(
            "SELECT approval_status FROM dbo.Service_Provider WHERE provider_id = @providerId AND is_deleted = 0",
            new { providerId });
    }

    /// <summary>The notifications that were sent to one store (newest first).</summary>
    public async Task<object> GetProviderNotificationsAsync(int providerId)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync(
            @"SELECT notification_id, notification_message AS message, notification_status AS status,
                     notification_date AS sent_at
              FROM dbo.Notification
              WHERE recipient_type = 'Provider' AND provider_id = @providerId
              ORDER BY notification_date DESC, notification_id DESC",
            new { providerId });
        return ToCamelRows(rows);
    }

    public async Task<AdminLoginInfo?> GetAdminLoginInfoAsync(string email)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<AdminLoginInfo>(
            "dbo.usp_Admin_GetLoginInfo", new { email }, commandType: CommandType.StoredProcedure);
    }

    // ------------------------------------------------------------------

    /// <summary>The procedures answer { success: 0, reason } when something is not allowed.</summary>
    private static string? FailureIn(List<Dictionary<string, object?>> rows)
    {
        if (rows.Count == 0) return null;
        var first = rows[0];
        if (first.TryGetValue("success", out var success) && success is bool ok && !ok)
            return first.TryGetValue("reason", out var reason) ? reason?.ToString() ?? "FAILED" : "FAILED";
        return null;
    }

    private static List<Dictionary<string, object?>> ToCamelRows(IEnumerable<dynamic> rows)
    {
        var list = new List<Dictionary<string, object?>>();
        foreach (IDictionary<string, object> row in rows)
        {
            var item = new Dictionary<string, object?>(row.Count);
            foreach (var (key, value) in row)
                item[ToCamel(key)] = value is DBNull ? null : value;
            list.Add(item);
        }
        return list;
    }

    /// <summary>customer_id -> customerId, year -> year</summary>
    private static string ToCamel(string name)
    {
        var parts = name.Split('_', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length == 0) return name;

        var sb = new StringBuilder(parts[0].Length == 0 ? "" : char.ToLowerInvariant(parts[0][0]) + parts[0][1..]);
        for (var i = 1; i < parts.Length; i++)
            sb.Append(char.ToUpperInvariant(parts[i][0])).Append(parts[i][1..]);
        return sb.ToString();
    }
}

/// <summary>The dashboard views in DATABASE.sql.</summary>
public enum AdminView
{
    vw_Admin_DashboardSummary,
    vw_Admin_BookingsByStatus,
    vw_Admin_ServiceStats,
    vw_Admin_ProviderStats,
    vw_Admin_MonthlyRevenue,
    vw_Admin_NewCustomersByMonth
}

public sealed class AdminLoginInfo
{
    public int AdministratorId { get; set; }
    public string AdminName { get; set; } = "";
    public string Email { get; set; } = "";
    public string? PasswordHash { get; set; }
    public bool IsActive { get; set; }
    public bool IsSuperAdmin { get; set; }
}
