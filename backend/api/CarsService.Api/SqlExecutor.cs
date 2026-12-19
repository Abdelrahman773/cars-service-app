using System.Data;
using CarsService.Api.Data;
using Microsoft.Data.SqlClient;

public class SqlExecutor
{
    private readonly IDbConnectionFactory _factory;

    public SqlExecutor(IDbConnectionFactory factory)
    {
        _factory = factory;
    }

    public int Execute(string sql, Dictionary<string, object> parameters)
    {
        using SqlConnection connection = (SqlConnection)_factory.Create();
        connection.Open();

        using SqlCommand command = new SqlCommand(sql, connection);

        foreach (var parameter in parameters)
        {
            command.Parameters.AddWithValue(parameter.Key, parameter.Value);
        }

        return command.ExecuteNonQuery();
    }

    public DataTable GetData(string sql, Dictionary<string, object> parameters)
    {
        using SqlConnection connection = (SqlConnection)_factory.Create();
        connection.Open();

        using SqlCommand command = new SqlCommand(sql, connection);

        foreach (var parameter in parameters)
        {
            command.Parameters.AddWithValue(parameter.Key, parameter.Value);
        }

        using SqlDataReader reader = command.ExecuteReader();

        DataTable table = new DataTable();
        table.Load(reader);

        return table;
    }
}