using System.Data;
using System.Text;
using CarsService.Api.Admin;
using CarsService.Api.Data;
using Dapper;

namespace CarsService.Api.Provider;

public sealed class ProviderDb
{
    private readonly IDbConnectionFactory _db;

    public ProviderDb(IDbConnectionFactory db) => _db = db;

    public async Task<DbOutcome> ListAsync(string procedure, object parameters)
    {
        using var conn = _db.Create();
        var rows = ToCamelRows(await conn.QueryAsync(procedure, parameters, commandType: CommandType.StoredProcedure));
        return FailureIn(rows) is string reason ? DbOutcome.Fail(reason) : DbOutcome.Success(rows);
    }

    public async Task<DbOutcome> RowAsync(string procedure, object parameters)
    {
        using var conn = _db.Create();
        var rows = ToCamelRows(await conn.QueryAsync(procedure, parameters, commandType: CommandType.StoredProcedure));
        if (rows.Count == 0) return DbOutcome.Fail("NOT_FOUND");
        return FailureIn(rows) is string reason ? DbOutcome.Fail(reason) : DbOutcome.Success(rows[0]);
    }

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
