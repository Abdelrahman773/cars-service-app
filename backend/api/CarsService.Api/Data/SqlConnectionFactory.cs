using System.Data;
using Microsoft.Data.SqlClient;

namespace CarsService.Api.Data;

/// <summary>Gives a new SQL Server connection. Dapper opens and closes it by itself.</summary>
public interface IDbConnectionFactory
{
    IDbConnection Create();
}

public sealed class SqlConnectionFactory : IDbConnectionFactory
{
    private readonly string _connectionString;

    public SqlConnectionFactory(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("CarsDb")
            ?? throw new InvalidOperationException(
                "Connection string 'CarsDb' is missing in appsettings.json.");
    }

    public IDbConnection Create() => new SqlConnection(_connectionString);
}
