using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Browse;

/// <summary>
/// Store opening hours, "open by default".
///
/// Rule for one hour of one day (used here and by the customer's free-hours list):
///   - a row in Service_Availability for that hour  -> its is_active decides (1 = open, 0 = closed)
///   - no row                                       -> open from 9:00 to 21:00 (last booking starts 9 PM, ends 10 PM),
///                                                     closed at night
/// So a new store is bookable 9 AM - 10 PM every day without doing anything, and the owner
/// only clicks the hours he wants to close (or night hours he wants to open).
/// No table change: closing = a row with is_active = 0.
/// </summary>
public static class StoreHours
{
    public const int DefaultOpenFrom = 9;   // 9:00 AM
    public const int DefaultOpenTo = 21;    // 9:00 PM is the last hour that starts (ends 10 PM)

    /// <summary>
    /// SQL that lists the 24 hours of @Day for @ProviderId with is_open, booking info and is_past.
    /// </summary>
    public const string DaySql = """
        WITH hours AS (
            SELECT TOP (24) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS INT) AS h
            FROM sys.all_objects
        )
        SELECT hrs.h AS Hour,
               RIGHT('0' + CAST(hrs.h AS VARCHAR(2)), 2) + ':00' AS Time,
               CAST(CASE
                        WHEN sa.availability_id IS NOT NULL THEN sa.is_active
                        WHEN hrs.h BETWEEN @OpenFrom AND @OpenTo THEN 1
                        ELSE 0
                    END AS BIT) AS IsOpen,
               CAST(CASE WHEN @Day < CAST(SYSDATETIME() AS DATE)
                           OR (@Day = CAST(SYSDATETIME() AS DATE) AND hrs.h <= DATEPART(HOUR, SYSDATETIME()))
                         THEN 1 ELSE 0 END AS BIT) AS IsPast,
               bk.booking_id AS BookingId,
               bk.status     AS BookingStatus,
               bk.customer_name AS CustomerName
        FROM hours AS hrs
        LEFT JOIN dbo.Service_Availability AS sa
               ON sa.provider_id = @ProviderId
              AND sa.[date] = @Day
              AND sa.available_time = TIMEFROMPARTS(hrs.h, 0, 0, 0, 0)
        OUTER APPLY (
            SELECT TOP (1) b.booking_id, b.status, cu.name AS customer_name
            FROM dbo.Booking AS b
            LEFT JOIN dbo.Customer AS cu ON cu.customer_id = b.customer_id
            WHERE b.provider_id = @ProviderId
              AND b.scheduled_date = @Day
              AND DATEPART(HOUR, b.scheduled_time) = hrs.h
              AND b.is_deleted = 0
              AND b.status IN ('Pending', 'Accepted', 'In Progress', 'Completed')
            ORDER BY b.booking_id DESC
        ) AS bk
        ORDER BY hrs.h;
        """;

    public sealed class HourRow
    {
        public int Hour { get; set; }
        public string Time { get; set; } = "";
        public bool IsOpen { get; set; }
        public bool IsPast { get; set; }
        public int? BookingId { get; set; }
        public string? BookingStatus { get; set; }
        public string? CustomerName { get; set; }
    }

    public static object Params(int providerId, DateTime day) => new
    {
        ProviderId = providerId,
        Day = day.Date,
        OpenFrom = DefaultOpenFrom,
        OpenTo = DefaultOpenTo,
    };
}

[ApiController]
[Route("api/provider/hours")]
[Authorize(Policy = Policies.ApprovedProvider)]
public sealed class StoreHoursController : ControllerBase
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _users;

    public StoreHoursController(IDbConnectionFactory db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    private int MeId => _users.Get().Id;

    // GET /api/provider/hours?date=yyyy-mm-dd -> the 24 hours of that day with their state
    [HttpGet]
    public async Task<IActionResult> GetDay([FromQuery] DateTime? date)
    {
        var day = (date ?? DateTime.Today).Date;
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<StoreHours.HourRow>(StoreHours.DaySql, StoreHours.Params(MeId, day));
        return Ok(new
        {
            date = day.ToString("yyyy-MM-dd"),
            defaultOpenFrom = StoreHours.DefaultOpenFrom,
            defaultOpenTo = StoreHours.DefaultOpenTo,
            hours = rows.Select(r => new
            {
                r.Hour,
                r.Time,
                state = r.BookingId is not null ? "booked" : r.IsOpen ? "open" : "closed",
                r.IsPast,
                r.BookingId,
                r.BookingStatus,
                r.CustomerName,
            }),
        });
    }

    public sealed record SetHourRequest(DateTime Date, int Hour, bool Open);

    // PUT /api/provider/hours  { date, hour: 0-23, open: true|false }
    [HttpPut]
    public async Task<IActionResult> SetHour([FromBody] SetHourRequest request)
    {
        if (request.Hour is < 0 or > 23)
            return BadRequest(new { message = "The hour must be between 0 and 23.", reason = "INVALID_HOUR" });

        var day = request.Date.Date;
        var now = DateTime.Now;
        if (day < now.Date || (day == now.Date && request.Hour <= now.Hour))
            return BadRequest(new { message = "This hour has already passed.", reason = "HOUR_PASSED" });

        using var conn = _db.Create();

        if (!request.Open)
        {
            var booked = await conn.ExecuteScalarAsync<int>("""
                SELECT COUNT(*) FROM dbo.Booking
                WHERE provider_id = @ProviderId AND scheduled_date = @Day
                  AND DATEPART(HOUR, scheduled_time) = @Hour
                  AND is_deleted = 0 AND status IN ('Pending', 'Accepted', 'In Progress', 'Completed');
                """, new { ProviderId = MeId, Day = day, request.Hour });
            if (booked > 0)
                return Conflict(new { message = "A customer booked this hour, so it cannot be closed.", reason = "HOUR_BOOKED" });
        }

        await conn.ExecuteAsync("""
            DECLARE @t TIME(0) = TIMEFROMPARTS(@Hour, 0, 0, 0, 0);
            IF EXISTS (SELECT 1 FROM dbo.Service_Availability
                       WHERE provider_id = @ProviderId AND [date] = @Day AND available_time = @t)
                UPDATE dbo.Service_Availability
                   SET is_active = @Open
                 WHERE provider_id = @ProviderId AND [date] = @Day AND available_time = @t;
            ELSE
                INSERT INTO dbo.Service_Availability ([date], available_time, provider_id, is_booked, is_active, created_at)
                VALUES (@Day, @t, @ProviderId, 0, @Open, SYSDATETIME());
            """, new { ProviderId = MeId, Day = day, request.Hour, Open = request.Open });

        return Ok(new { success = true, date = day.ToString("yyyy-MM-dd"), request.Hour, state = request.Open ? "open" : "closed" });
    }
}
