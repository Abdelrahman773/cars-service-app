using CarsService.Api.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace CarsService.Api.Booking
{
    [ApiController]
    [Route("api/[controller]")]
    public class ServicesController : ControllerBase
    {
        private readonly IDbConnectionFactory db;

        public ServicesController(IDbConnectionFactory db)
        {
            this.db = db;
        }

        // Get service by ID
        [HttpGet("{id}")]
        public IActionResult GetServiceById(int id)
        {
            using SqlConnection con = (SqlConnection)db.Create();

            using SqlCommand cmd = new SqlCommand(
                "GetServiceById", con);

            cmd.CommandType =
                System.Data.CommandType.StoredProcedure;

            cmd.Parameters.AddWithValue("@ID", id);

            con.Open();

            using SqlDataReader reader = cmd.ExecuteReader();

            if (reader.Read())
            {
                var service = new
                {
                    ID = reader["ServiceID"],
                    Name = reader["Name"],
                    Price = reader["Price"],
                    Description = reader["Description"]
                };

                return Ok(service);
            }

            return NotFound("Service not found");
        }

        // Get services by category
        [HttpGet("category/{categoryId}")]
        public IActionResult GetServicesByCategory(int categoryId)
        {
            using SqlConnection con = (SqlConnection)db.Create();

            using SqlCommand cmd = new SqlCommand(
                "GetServicesByCategory", con);

            cmd.CommandType =
                System.Data.CommandType.StoredProcedure;

            cmd.Parameters.AddWithValue(
                "@CategoryID", categoryId);

            con.Open();

            using SqlDataReader reader = cmd.ExecuteReader();

            var services = new List<object>();

            while (reader.Read())
            {
                services.Add(new
                {
                    ID = reader["ServiceID"],
                    Name = reader["Name"],
                    Price = reader["Price"]
                });
            }

            return Ok(services);
        }
    }
}