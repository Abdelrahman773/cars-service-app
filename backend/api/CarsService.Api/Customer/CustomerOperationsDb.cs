using System.Data;
using System.Text;
using CarsService.Api.Data;
using Dapper;

namespace CarsService.Api.Customer;

public sealed class CustomerOperationsDb
{
    private readonly IDbConnectionFactory _db;

    public CustomerOperationsDb(IDbConnectionFactory db) => _db = db;

    public async Task<List<Dictionary<string, object?>>> ListAsync(string procedure, object parameters)
    {
        using var conn = _db.Create();
        return ToCamelRows(await conn.QueryAsync(procedure, parameters, commandType: CommandType.StoredProcedure));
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
