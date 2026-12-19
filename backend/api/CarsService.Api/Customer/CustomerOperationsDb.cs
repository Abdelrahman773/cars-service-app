using System.Data;
using System.Text;
using CarsService.Api.Data;
using Dapper;
using Microsoft.Data.SqlClient;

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

    public async Task<List<Dictionary<string, object?>>> ListVehiclesAsync(int customerId)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            SELECT vehicle_id, brand, model, publish_year, vehicle_number, vehicle_character
            FROM dbo.Vehicle
            WHERE customer_id = @CustomerId
            ORDER BY vehicle_id;
            """, new { CustomerId = customerId });
        return ToCamelRows(rows);
    }

    public async Task<VehicleWriteResult> InsertVehicleAsync(
        int customerId, string? brand, string? model, int? publishYear, string? vehicleNumber, string? vehicleCharacter)
    {
        using var conn = _db.Create();
        try
        {
            var id = await conn.ExecuteScalarAsync<int>("""
                INSERT INTO dbo.Vehicle (brand, model, publish_year, vehicle_number, vehicle_character, customer_id)
                OUTPUT INSERTED.vehicle_id
                VALUES (@Brand, @Model, @PublishYear, @VehicleNumber, @VehicleCharacter, @CustomerId);
                """, new
            {
                CustomerId = customerId,
                Brand = brand,
                Model = model,
                PublishYear = publishYear,
                VehicleNumber = vehicleNumber,
                VehicleCharacter = vehicleCharacter
            });

            var rows = await conn.QueryAsync("""
                SELECT vehicle_id, brand, model, publish_year, vehicle_number, vehicle_character
                FROM dbo.Vehicle
                WHERE vehicle_id = @VehicleId;
                """, new { VehicleId = id });

            return new VehicleWriteResult("OK", ToCamelRows(rows).First());
        }
        catch (SqlException ex) when (ex.Number is 2627 or 2601)
        {
            return new VehicleWriteResult("DUPLICATE_PLATE", null);
        }
    }

    public async Task<VehicleWriteResult> UpdateVehicleAsync(
        int customerId, int vehicleId, string? brand, string? model, int? publishYear, string? vehicleNumber, string? vehicleCharacter)
    {
        using var conn = _db.Create();
        try
        {
            var rows = await conn.QueryAsync("""
                UPDATE dbo.Vehicle
                   SET brand = @Brand,
                       model = @Model,
                       publish_year = @PublishYear,
                       vehicle_number = @VehicleNumber,
                       vehicle_character = @VehicleCharacter
                 WHERE vehicle_id = @VehicleId AND customer_id = @CustomerId;

                SELECT vehicle_id, brand, model, publish_year, vehicle_number, vehicle_character
                FROM dbo.Vehicle
                WHERE vehicle_id = @VehicleId AND customer_id = @CustomerId;
                """, new
            {
                CustomerId = customerId,
                VehicleId = vehicleId,
                Brand = brand,
                Model = model,
                PublishYear = publishYear,
                VehicleNumber = vehicleNumber,
                VehicleCharacter = vehicleCharacter
            });

            var row = ToCamelRows(rows).FirstOrDefault();
            return row is null ? new VehicleWriteResult("NOT_FOUND", null) : new VehicleWriteResult("OK", row);
        }
        catch (SqlException ex) when (ex.Number is 2627 or 2601)
        {
            return new VehicleWriteResult("DUPLICATE_PLATE", null);
        }
    }

    public async Task<Dictionary<string, object?>> DeleteVehicleAsync(int customerId, int vehicleId)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            IF NOT EXISTS (SELECT 1 FROM dbo.Vehicle WHERE vehicle_id = @VehicleId AND customer_id = @CustomerId)
                SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_VEHICLE' AS reason;
            ELSE IF EXISTS (SELECT 1 FROM dbo.Booking WHERE vehicle_id = @VehicleId)
                SELECT CAST(0 AS BIT) AS success, 'HAS_BOOKINGS' AS reason;
            ELSE
            BEGIN
                DELETE FROM dbo.Mechanic_Fixes_Vehicle WHERE vehicle_id = @VehicleId;
                DELETE FROM dbo.Vehicle WHERE vehicle_id = @VehicleId AND customer_id = @CustomerId;
                SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
            END
            """, new { CustomerId = customerId, VehicleId = vehicleId });

        return ToCamelRows(rows).First();
    }

    public async Task<List<Dictionary<string, object?>>> ListBookingsAsync(int customerId)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            SELECT b.booking_id, b.status, b.scheduled_date, b.scheduled_time, b.price,
                   b.created_at, b.rejection_reason,
                   s.service_id, s.name AS service_name, s.duration,
                   p.provider_id, p.service_name AS provider_name,
                   sc.center_id, sc.center_name,
                   v.vehicle_id, v.brand, v.model, v.vehicle_number
            FROM dbo.Booking AS b
            JOIN dbo.Service AS s          ON s.service_id = b.service_id
            JOIN dbo.Service_Provider AS p ON p.provider_id = b.provider_id
            JOIN dbo.Service_Center AS sc  ON sc.center_id = b.center_id
            JOIN dbo.Vehicle AS v          ON v.vehicle_id = b.vehicle_id
            WHERE b.customer_id = @CustomerId
              AND b.is_deleted = 0
            ORDER BY b.created_at DESC, b.booking_id DESC;
            """, new { CustomerId = customerId });
        return ToCamelRows(rows);
    }

    public async Task<Dictionary<string, object?>> CreateBookingAsync(
        int customerId, int vehicleId, int serviceId, int? centerId, DateTime scheduledDate, TimeSpan scheduledTime)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            IF NOT EXISTS (SELECT 1 FROM dbo.Vehicle WHERE vehicle_id = @VehicleId AND customer_id = @CustomerId)
            BEGIN
                SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_VEHICLE' AS reason, CAST(NULL AS INT) AS booking_id;
                RETURN;
            END

            DECLARE @price DECIMAL(10,2), @provider_id INT;
            SELECT @price = price, @provider_id = provider_id
            FROM dbo.Service
            WHERE service_id = @ServiceId AND is_active = 1;

            IF @price IS NULL
            BEGIN
                SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_SERVICE' AS reason, CAST(NULL AS INT) AS booking_id;
                RETURN;
            END

            DECLARE @center_id INT = @CenterId;
            IF @center_id IS NULL
                SELECT TOP (1) @center_id = center_id
                FROM dbo.Service_Center
                WHERE provider_id = @provider_id AND is_active = 1
                ORDER BY center_id;

            IF @center_id IS NULL
            BEGIN
                SELECT CAST(0 AS BIT) AS success, 'NO_CENTER' AS reason, CAST(NULL AS INT) AS booking_id;
                RETURN;
            END

            DECLARE @rate DECIMAL(5,2) = ISNULL((
                SELECT TOP (1) rate_percent FROM dbo.Commission_Rate
                WHERE effective_from <= SYSDATETIME()
                ORDER BY effective_from DESC, rate_id DESC), 0);

            DECLARE @booking_id INT;

            BEGIN TRANSACTION;

            INSERT INTO dbo.Booking
                (customer_id, vehicle_id, provider_id, center_id, service_id,
                 scheduled_date, scheduled_time, price, platform_commission, status, created_at, updated_at)
            VALUES
                (@CustomerId, @VehicleId, @provider_id, @center_id, @ServiceId,
                 @ScheduledDate, @ScheduledTime, @price,
                 CAST(ROUND(@price * @rate / 100.0, 2) AS DECIMAL(10,2)), 'Pending', SYSDATETIME(), SYSDATETIME());

            SET @booking_id = CAST(SCOPE_IDENTITY() AS INT);

            INSERT INTO dbo.Appointment (appointment_date, appointment_time, appointment_status, booking_id)
            VALUES (@ScheduledDate, @ScheduledTime, 'Pending', @booking_id);

            COMMIT TRANSACTION;

            SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @booking_id AS booking_id,
                   @price AS price, @provider_id AS provider_id, @center_id AS center_id;
            """, new
        {
            CustomerId = customerId,
            VehicleId = vehicleId,
            ServiceId = serviceId,
            CenterId = centerId,
            ScheduledDate = scheduledDate,
            ScheduledTime = scheduledTime
        });

        return ToCamelRows(rows).First();
    }

    public async Task<Dictionary<string, object?>> CancelBookingAsync(int customerId, int bookingId)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                            WHERE booking_id = @BookingId AND customer_id = @CustomerId AND is_deleted = 0)
            BEGIN
                SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_BOOKING' AS reason;
                RETURN;
            END

            IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                            WHERE booking_id = @BookingId AND status IN ('Pending', 'Accepted'))
            BEGIN
                SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
                RETURN;
            END

            DECLARE @provider_id INT, @scheduled_date DATE, @scheduled_time TIME(0);
            SELECT @provider_id = provider_id, @scheduled_date = scheduled_date, @scheduled_time = scheduled_time
            FROM dbo.Booking
            WHERE booking_id = @BookingId;

            BEGIN TRANSACTION;

            UPDATE dbo.Booking
               SET status = 'Cancelled', updated_at = SYSDATETIME()
             WHERE booking_id = @BookingId;

            UPDATE dbo.Appointment
               SET appointment_status = 'Cancelled'
             WHERE booking_id = @BookingId;

            UPDATE dbo.Service_Availability
               SET is_booked = 0
             WHERE provider_id = @provider_id
               AND [date] = @scheduled_date
               AND available_time = @scheduled_time;

            COMMIT TRANSACTION;

            SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @BookingId AS booking_id;
            """, new { CustomerId = customerId, BookingId = bookingId });

        return ToCamelRows(rows).First();
    }

    public async Task<List<Dictionary<string, object?>>> ListProvidersAsync(int? categoryId, string? city)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync("""
            SELECT p.provider_id, p.service_name, p.phone_number, p.service_address,
                   p.description, p.logo_url, p.category_id, c.Company_name AS category_name,
                   loc.city
            FROM dbo.Service_Provider AS p
            JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
            OUTER APPLY (
                SELECT TOP (1) l.city
                FROM dbo.Service_Center AS sc
                JOIN dbo.Location AS l ON l.center_id = sc.center_id
                WHERE sc.provider_id = p.provider_id AND sc.is_active = 1
                ORDER BY l.is_primary DESC, l.location_id
            ) AS loc
            WHERE p.is_deleted = 0
              AND p.approval_status = 'Approved'
              AND (@CategoryId IS NULL OR p.category_id = @CategoryId)
              AND (@City IS NULL OR loc.city LIKE '%' + @City + '%')
            ORDER BY p.service_name;
            """, new { CategoryId = categoryId, City = string.IsNullOrWhiteSpace(city) ? null : city.Trim() });
        return ToCamelRows(rows);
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
