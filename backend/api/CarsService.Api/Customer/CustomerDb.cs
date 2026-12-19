using System.Data;

namespace CarsService.Api.Customer
{
    public class CustomerDb
    {
        private readonly SqlExecutor _sqlExecutor;

        public CustomerDb(SqlExecutor sqlExecutor)
        {
            _sqlExecutor = sqlExecutor;
        }

        public bool IsEmailRegistered(string email)
        {
            string sql = """
                SELECT COUNT(*)
                FROM Customer
                WHERE Email = @Email;
            """;

            var parameters = new Dictionary<string, object>
            {
                { "@Email", email }
            };

            DataTable result = _sqlExecutor.GetData(sql, parameters);

            return Convert.ToInt32(result.Rows[0][0]) > 0;
        }

        public bool IsPhoneNumberRegistered(string phone_number )
        {
            string sql = """
                SELECT COUNT(*)
                FROM Customer
                WHERE phone_number = @Phone_Number;
            """;

            var parameters = new Dictionary<string, object>
            {
                { "@Phone_Number", phone_number }
            };

            DataTable result = _sqlExecutor.GetData(sql, parameters);

            return Convert.ToInt32(result.Rows[0][0]) > 0;
        }

        public int GetCustomerIdByEmail(string email)
        {
            string sql = """
                SELECT customer_id
                FROM Customer
                WHERE Email = @Email;
            """;

            var parameters = new Dictionary<string, object>
            {
                { "@Email", email }
            };

            DataTable result = _sqlExecutor.GetData(sql, parameters);
    
            if (result.Rows.Count == 0)
            {
                return 0;
            }

            return Convert.ToInt32(result.Rows[0][0]);
        }

        public Dictionary<string, object>? getCustomerInfoByEmail(string email)
        {
            string sql = """
                SELECT customer_id,name, email, phone_number,password_hash
                FROM Customer
                WHERE email = @Email;
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@Email", email }
            };
            DataTable result = _sqlExecutor.GetData(sql, parameters);

            if (result.Rows.Count == 0)
            {
                return null;
            }
            return new Dictionary<string, object>
            {
                { "customerId", result.Rows[0][0] },
                { "name", result.Rows[0][1] },
                { "email", result.Rows[0][2] },
                { "phone_number", result.Rows[0][3] },
                { "password_hash", result.Rows[0][4] }
            };
        }

        public Dictionary<string, object>? getStoresInfoByEmail(string email)
        {
            string sql = """
                SELECT Provider_id,service_name, email,password_hash,service_address,account_status
                FROM Service_Provider
                WHERE email = @Email;
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@Email", email }
            };
            DataTable result = _sqlExecutor.GetData(sql, parameters);

            if (result.Rows.Count == 0)
            {
                return null;
            }
            return new Dictionary<string, object>
            {
                { "providerId", result.Rows[0][0] },
                { "service_name", result.Rows[0][1] },
                { "service_email", result.Rows[0][2] },
                {"service_password_hash", result.Rows[0][3] },
                { "service_address", result.Rows[0][4] },
                { "account_status", result.Rows[0][5] }
            };
        }

        public bool RegisterCustomer(
            string name,
            string email,
            string phone_number,
            string password_hash)
        {
            string sql = """
                INSERT INTO Customer (name, email, phone_number, password_hash)
                VALUES (@Name, @Email, @phone_number, @password_hash);
            """;

            var parameters = new Dictionary<string, object>
            {
                { "@Name", name },
                { "@Email", email },    
                { "@phone_number", phone_number },
                { "@password_hash", password_hash }
            };

            int result = _sqlExecutor.Execute(sql, parameters);

            return result > 0;
        }

        public bool RegisterStore(
            string name,
            string email,
            string phone_number,
            string password_hash,
            string service_address,
            int category_id)
        {
            string sql = """
                INSERT INTO Service_Provider (service_name, email, phone_number, password_hash,service_address,category_id)
                VALUES (@Name, @Email, @phone_number, @password_hash,@service_address,@category_id);
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@Name", name },
                { "@Email", email },
                { "@phone_number", phone_number },
                { "@password_hash", password_hash },
                { "@service_address", service_address },
                { "@category_id", category_id } // Assuming company name is the same as service name for this example
            };
            int result = _sqlExecutor.Execute(sql, parameters);
            return result > 0;
        }

        public bool  IsStoreEmailRegistered(string email)
        {
            string sql = """
                SELECT COUNT(*)
                FROM Service_Provider
                WHERE email = @Email;
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@Email", email }
            };
            DataTable result = _sqlExecutor.GetData(sql, parameters);
            return Convert.ToInt32(result.Rows[0][0]) > 0;
        }

        public bool IsStorePhoneNumberRegistered(string phone_number)
        {
            string sql = """
                SELECT COUNT(*)
                FROM Service_Provider
                WHERE phone_number = @Phone_Number;
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@Phone_Number", phone_number }
            };
            DataTable result = _sqlExecutor.GetData(sql, parameters);
            return Convert.ToInt32(result.Rows[0][0]) > 0;
        }

        public int getCategoryIdByName(string category_name)
        {
            string sql = """
                SELECT category_id
                FROM Service_Category
                WHERE Company_name = @category_name;
            """;
            var parameters = new Dictionary<string, object>
            {
                { "@category_name", category_name }
            };
            DataTable result = _sqlExecutor.GetData(sql, parameters);
            if (result.Rows.Count == 0)
            {
                return 0;
            }
            return Convert.ToInt32(result.Rows[0][0]);
        }

    }
}