using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Browse;

/// <summary>
/// What a customer sees before booking: the list of stores (search + filters),
/// one store's page (info, services, branches) and the store's free hours for a day.
/// The booking itself is still made by POST /api/customer/bookings.
/// Also: the customer's review of a completed booking (POST bookings/{id}/review).
/// Only Approved stores, active services and active branches are shown.
/// </summary>
[ApiController]
[Route("api/customer/browse")]
[Authorize(Policy = Policies.Customer)]
public sealed class CustomerBrowseController : ControllerBase
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _users;

    public CustomerBrowseController(IDbConnectionFactory db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    // GET /api/customer/browse/providers
    //   ?search=&categoryIds=1,3&city=&minPrice=&maxPrice=&minRating=&sort=rating|name|price
    // categoryIds: one or more store types (categoryId= still works for one).
    // minPrice / maxPrice: the store has at least one active service in that price range.
    // minRating: average rating at least this (stores with no reviews count as 0).
    [HttpGet("providers")]
    public async Task<IActionResult> ListProviders(
        [FromQuery] string? search, [FromQuery] int? categoryId, [FromQuery] string? categoryIds,
        [FromQuery] string? city, [FromQuery] decimal? minPrice, [FromQuery] decimal? maxPrice,
        [FromQuery] decimal? minRating, [FromQuery] string? sort)
    {
        var cats = (categoryIds ?? "")
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .Select(x => int.TryParse(x, out var id) ? id : 0)
            .Where(id => id > 0)
            .ToList();
        if (categoryId is > 0) cats.Add(categoryId.Value);
        if (minPrice is < 0) minPrice = null;
        if (maxPrice is < 0) maxPrice = null;
        if (minPrice is not null && maxPrice is not null && minPrice > maxPrice)
            (minPrice, maxPrice) = (maxPrice, minPrice);

        var orderBy = (sort ?? "").ToLowerInvariant() switch
        {
            "name" => "p.service_name",
            "price" => "CASE WHEN s.min_price IS NULL THEN 1 ELSE 0 END, s.min_price, p.service_name",
            _ => "ISNULL(r.avg_rating, 0) DESC, ISNULL(r.reviews_count, 0) DESC, p.service_name",
        };

        using var conn = _db.Create();
        var rows = await conn.QueryAsync<StoreCard>($"""
            SELECT p.provider_id      AS ProviderId,
                   p.service_name     AS Name,
                   p.description      AS Description,
                   p.logo_url         AS LogoUrl,
                   p.category_id      AS CategoryId,
                   c.Company_name     AS CategoryName,
                   loc.city           AS City,
                   loc.area           AS Area,
                   CAST(r.avg_rating AS DECIMAL(3,1)) AS Rating,
                   ISNULL(r.reviews_count, 0) AS ReviewsCount,
                   ISNULL(s.services_count, 0) AS ServicesCount,
                   s.min_price        AS StartingPrice,
                   (SELECT DATEDIFF_BIG(SECOND, '2000-01-01', ph.updated_at) FROM dbo.Photo AS ph
                     WHERE ph.owner_type = 'Provider' AND ph.owner_id = p.provider_id) AS PhotoVersion
            FROM dbo.Service_Provider AS p
            JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
            OUTER APPLY (
                SELECT TOP (1) l.city, l.area
                FROM dbo.Service_Center AS sc
                JOIN dbo.Location AS l ON l.center_id = sc.center_id
                WHERE sc.provider_id = p.provider_id AND sc.is_active = 1
                ORDER BY l.is_primary DESC, l.location_id
            ) AS loc
            OUTER APPLY (
                SELECT AVG(CAST(rv.rating AS DECIMAL(4,2))) AS avg_rating, COUNT(*) AS reviews_count
                FROM dbo.Review AS rv
                WHERE rv.provider_id = p.provider_id
            ) AS r
            OUTER APPLY (
                SELECT COUNT(*) AS services_count, MIN(sv.price) AS min_price
                FROM dbo.Service AS sv
                WHERE sv.provider_id = p.provider_id AND sv.is_active = 1
            ) AS s
            WHERE p.is_deleted = 0
              AND p.approval_status = 'Approved'
              AND (@AnyCategory = 1 OR p.category_id IN @CategoryIds)
              AND (@MinRating IS NULL OR ISNULL(r.avg_rating, 0) >= @MinRating)
              AND (@MinPrice IS NULL AND @MaxPrice IS NULL OR EXISTS (
                    SELECT 1 FROM dbo.Service AS sv3
                    WHERE sv3.provider_id = p.provider_id AND sv3.is_active = 1
                      AND (@MinPrice IS NULL OR sv3.price >= @MinPrice)
                      AND (@MaxPrice IS NULL OR sv3.price <= @MaxPrice)))
              AND (@City IS NULL OR EXISTS (
                    SELECT 1 FROM dbo.Service_Center AS sc2
                    JOIN dbo.Location AS l2 ON l2.center_id = sc2.center_id
                    WHERE sc2.provider_id = p.provider_id AND sc2.is_active = 1 AND l2.city = @City))
              AND (@Search IS NULL
                   OR p.service_name LIKE @Search
                   OR p.description LIKE @Search
                   OR c.Company_name LIKE @Search
                   OR EXISTS (SELECT 1 FROM dbo.Service AS sv2
                              WHERE sv2.provider_id = p.provider_id AND sv2.is_active = 1
                                AND (sv2.name LIKE @Search OR sv2.description LIKE @Search)))
            ORDER BY {orderBy};
            """, new
        {
            AnyCategory = cats.Count == 0 ? 1 : 0,
            CategoryIds = cats.Count == 0 ? new List<int> { 0 } : cats.Distinct().ToList(),
            MinPrice = minPrice,
            MaxPrice = maxPrice,
            MinRating = minRating is > 0 ? minRating : null,
            City = string.IsNullOrWhiteSpace(city) ? null : city.Trim(),
            Search = string.IsNullOrWhiteSpace(search) ? null : "%" + EscapeLike(search.Trim()) + "%",
        });

        return Ok(rows);
    }

    // GET /api/customer/browse/cities  -> the cities that have at least one open branch (for the filter)
    [HttpGet("cities")]
    public async Task<IActionResult> ListCities()
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<string>("""
            SELECT DISTINCT l.city
            FROM dbo.Location AS l
            JOIN dbo.Service_Center AS sc ON sc.center_id = l.center_id AND sc.is_active = 1
            JOIN dbo.Service_Provider AS p ON p.provider_id = sc.provider_id
            WHERE p.is_deleted = 0 AND p.approval_status = 'Approved'
            ORDER BY l.city;
            """);
        return Ok(rows);
    }

    // GET /api/customer/browse/providers/{providerId}  -> store info + services + branches
    [HttpGet("providers/{providerId:int}")]
    public async Task<IActionResult> GetProvider(int providerId)
    {
        using var conn = _db.Create();
        using var grid = await conn.QueryMultipleAsync("""
            SELECT p.provider_id      AS ProviderId,
                   p.service_name     AS Name,
                   p.description      AS Description,
                   p.logo_url         AS LogoUrl,
                   p.phone_number     AS Phone,
                   p.service_address  AS Address,
                   p.category_id      AS CategoryId,
                   c.Company_name     AS CategoryName,
                   CAST((SELECT AVG(CAST(rating AS DECIMAL(4,2))) FROM dbo.Review WHERE provider_id = p.provider_id) AS DECIMAL(3,1)) AS Rating,
                   (SELECT COUNT(*) FROM dbo.Review WHERE provider_id = p.provider_id) AS ReviewsCount,
                   (SELECT DATEDIFF_BIG(SECOND, '2000-01-01', ph.updated_at) FROM dbo.Photo AS ph
                     WHERE ph.owner_type = 'Provider' AND ph.owner_id = p.provider_id) AS PhotoVersion
            FROM dbo.Service_Provider AS p
            JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
            WHERE p.provider_id = @Id AND p.is_deleted = 0 AND p.approval_status = 'Approved';

            SELECT service_id AS ServiceId, name AS Name, description AS Description,
                   price AS Price, duration AS Duration
            FROM dbo.Service
            WHERE provider_id = @Id AND is_active = 1
            ORDER BY name;

            SELECT sc.center_id AS CenterId, sc.center_name AS CenterName, sc.contact_info AS Phone,
                   l.street AS Street, l.area AS Area, l.city AS City,
                   l.latitude AS Latitude, l.longitude AS Longitude,
                   (SELECT DATEDIFF_BIG(SECOND, '2000-01-01', ph.updated_at) FROM dbo.Photo AS ph
                     WHERE ph.owner_type = 'Center' AND ph.owner_id = sc.center_id) AS PhotoVersion
            FROM dbo.Service_Center AS sc
            OUTER APPLY (
                SELECT TOP (1) street, area, city, latitude, longitude FROM dbo.Location
                WHERE center_id = sc.center_id
                ORDER BY is_primary DESC, location_id
            ) AS l
            WHERE sc.provider_id = @Id AND sc.is_active = 1
            ORDER BY sc.center_id;

            SELECT TOP (20) r.review_id AS ReviewId, r.rating AS Rating, r.review_comment AS Comment,
                   r.review_date AS ReviewDate, s.name AS ServiceName,
                   LEFT(cu.name, CHARINDEX(' ', cu.name + ' ') - 1) AS CustomerName
            FROM dbo.Review AS r
            LEFT JOIN dbo.Service AS s ON s.service_id = r.service_id
            LEFT JOIN dbo.Customer AS cu ON cu.customer_id = r.customer_id
            WHERE r.provider_id = @Id
            ORDER BY r.review_date DESC, r.review_id DESC;
            """, new { Id = providerId });

        var store = await grid.ReadFirstOrDefaultAsync<StoreDetails>();
        if (store is null)
            return NotFound(new { message = "This store is not available.", reason = "UNKNOWN_STORE" });

        var services = (await grid.ReadAsync<StoreService>()).ToList();
        var centers = (await grid.ReadAsync<StoreCenter>()).ToList();
        var reviews = (await grid.ReadAsync<PublicReview>()).ToList();
        var city = centers.Select(c => c.City).FirstOrDefault(c => !string.IsNullOrWhiteSpace(c));

        store.City = city;
        return Ok(new { store, services, centers, reviews });
    }

    // GET /api/customer/browse/providers/{providerId}/slots?date=yyyy-mm-dd
    // The store's open hours that day (open by default 9 AM - 10 PM, see StoreHours),
    // minus hours already booked and hours that have passed.
    [HttpGet("providers/{providerId:int}/slots")]
    public async Task<IActionResult> GetFreeSlots(int providerId, [FromQuery] DateTime? date)
    {
        var day = (date ?? DateTime.Today).Date;
        if (day < DateTime.Today)
            return Ok(Array.Empty<object>());

        using var conn = _db.Create();
        var approved = await conn.ExecuteScalarAsync<int>("""
            SELECT COUNT(*) FROM dbo.Service_Provider
            WHERE provider_id = @Id AND is_deleted = 0 AND approval_status = 'Approved';
            """, new { Id = providerId });
        if (approved == 0)
            return Ok(Array.Empty<object>());

        var hours = await conn.QueryAsync<StoreHours.HourRow>(StoreHours.DaySql, StoreHours.Params(providerId, day));
        var free = hours
            .Where(h => h.IsOpen && !h.IsPast && h.BookingId is null)
            .Select(h => new FreeSlot { AvailabilityId = h.Hour, Time = h.Time });
        return Ok(free);
    }

    // ---------- reviews ----------

    public sealed record ReviewRequest(int Rating, string? Comment);

    // POST /api/customer/browse/bookings/{bookingId}/review  { rating: 1-5, comment }
    // Only for the customer's own Completed booking, once per booking. The store gets a notification.
    [HttpPost("bookings/{bookingId:int}/review")]
    public async Task<IActionResult> CreateReview(int bookingId, [FromBody] ReviewRequest request)
    {
        if (request.Rating is < 1 or > 5)
            return BadRequest(new { message = "Choose from 1 to 5 stars.", reason = "INVALID_RATING" });
        var comment = string.IsNullOrWhiteSpace(request.Comment) ? null : request.Comment.Trim();
        if (comment is { Length: > 1000 })
            return BadRequest(new { message = "Keep the comment under 1000 characters.", reason = "COMMENT_TOO_LONG" });

        var customerId = _users.Get().Id;
        using var conn = _db.Create();
        var result = await conn.QueryFirstAsync<ReviewResult>("""
            SET XACT_ABORT ON;
            DECLARE @provider_id INT, @service_id INT, @status VARCHAR(20), @service_name NVARCHAR(100), @customer_name NVARCHAR(100);
            SELECT @provider_id = b.provider_id, @service_id = b.service_id, @status = b.status,
                   @service_name = s.name, @customer_name = cu.name
            FROM dbo.Booking AS b
            LEFT JOIN dbo.Service AS s ON s.service_id = b.service_id
            LEFT JOIN dbo.Customer AS cu ON cu.customer_id = b.customer_id
            WHERE b.booking_id = @BookingId AND b.customer_id = @CustomerId AND b.is_deleted = 0;

            IF @provider_id IS NULL
            BEGIN SELECT CAST(0 AS BIT) AS Success, 'UNKNOWN_BOOKING' AS Reason, CAST(NULL AS INT) AS ReviewId; RETURN; END
            IF @status <> 'Completed'
            BEGIN SELECT CAST(0 AS BIT) AS Success, 'NOT_COMPLETED' AS Reason, CAST(NULL AS INT) AS ReviewId; RETURN; END
            IF EXISTS (SELECT 1 FROM dbo.Review WHERE booking_id = @BookingId)
            BEGIN SELECT CAST(0 AS BIT) AS Success, 'ALREADY_REVIEWED' AS Reason, CAST(NULL AS INT) AS ReviewId; RETURN; END

            BEGIN TRANSACTION;
            INSERT INTO dbo.Review (rating, review_date, review_comment, customer_id, provider_id, service_id, booking_id)
            VALUES (@Rating, CAST(SYSDATETIME() AS DATE), @Comment, @CustomerId, @provider_id, @service_id, @BookingId);
            DECLARE @review_id INT = CAST(SCOPE_IDENTITY() AS INT);

            INSERT INTO dbo.Notification
                (recipient_id, notification_message, notification_status, notification_date,
                 customer_id, recipient_type, provider_id, notification_type, related_id)
            VALUES
                (@provider_id,
                 ISNULL(@customer_name, N'A customer') + N' rated you ' + CAST(@Rating AS NVARCHAR(1)) + N'/5 for '
                   + ISNULL(@service_name, N'a service') + N' (booking #' + CAST(@BookingId AS NVARCHAR(10)) + N')'
                   + CASE WHEN @Comment IS NULL THEN N'.' ELSE N': "' + LEFT(@Comment, 120) + N'"' END,
                 'Unread', GETDATE(), NULL, 'Provider', @provider_id, 'Review', @review_id);
            COMMIT TRANSACTION;

            SELECT CAST(1 AS BIT) AS Success, 'OK' AS Reason, @review_id AS ReviewId;
            """, new { BookingId = bookingId, CustomerId = customerId, request.Rating, Comment = comment });

        if (result.Success)
            return Ok(new { success = true, reviewId = result.ReviewId, bookingId, rating = request.Rating, comment });

        return result.Reason switch
        {
            "UNKNOWN_BOOKING" => NotFound(new { message = "Booking not found.", reason = result.Reason }),
            "NOT_COMPLETED" => Conflict(new { message = "You can rate a booking after the work is completed.", reason = result.Reason }),
            "ALREADY_REVIEWED" => Conflict(new { message = "You already rated this booking.", reason = result.Reason }),
            _ => BadRequest(new { message = result.Reason, reason = result.Reason }),
        };
    }

    // GET /api/customer/browse/my-reviews -> the reviews this customer wrote (to show stars in My bookings)
    [HttpGet("my-reviews")]
    public async Task<IActionResult> MyReviews()
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<MyReview>("""
            SELECT review_id AS ReviewId, booking_id AS BookingId, rating AS Rating,
                   review_comment AS Comment, review_date AS ReviewDate
            FROM dbo.Review
            WHERE customer_id = @Id AND booking_id IS NOT NULL
            ORDER BY review_id DESC;
            """, new { Id = _users.Get().Id });
        return Ok(rows);
    }

    private static string EscapeLike(string text) =>
        text.Replace("[", "[[]").Replace("%", "[%]").Replace("_", "[_]");

    public sealed class StoreCard
    {
        public int ProviderId { get; set; }
        public string Name { get; set; } = "";
        public string? Description { get; set; }
        public string? LogoUrl { get; set; }
        public int CategoryId { get; set; }
        public string CategoryName { get; set; } = "";
        public string? City { get; set; }
        public string? Area { get; set; }
        public decimal? Rating { get; set; }
        public int ReviewsCount { get; set; }
        public int ServicesCount { get; set; }
        public decimal? StartingPrice { get; set; }
        public long? PhotoVersion { get; set; }
    }

    public sealed class StoreDetails
    {
        public int ProviderId { get; set; }
        public string Name { get; set; } = "";
        public string? Description { get; set; }
        public string? LogoUrl { get; set; }
        public string Phone { get; set; } = "";
        public string Address { get; set; } = "";
        public int CategoryId { get; set; }
        public string CategoryName { get; set; } = "";
        public decimal? Rating { get; set; }
        public int ReviewsCount { get; set; }
        public string? City { get; set; }
        public long? PhotoVersion { get; set; }
    }

    public sealed class StoreService
    {
        public int ServiceId { get; set; }
        public string Name { get; set; } = "";
        public string? Description { get; set; }
        public decimal Price { get; set; }
        public int? Duration { get; set; }
    }

    public sealed class StoreCenter
    {
        public int CenterId { get; set; }
        public string CenterName { get; set; } = "";
        public string Phone { get; set; } = "";
        public string? Street { get; set; }
        public string? Area { get; set; }
        public string? City { get; set; }
        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }
        public long? PhotoVersion { get; set; }
    }

    public sealed class PublicReview
    {
        public int ReviewId { get; set; }
        public int Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime? ReviewDate { get; set; }
        public string? ServiceName { get; set; }
        public string? CustomerName { get; set; }
    }

    public sealed class MyReview
    {
        public int ReviewId { get; set; }
        public int BookingId { get; set; }
        public int Rating { get; set; }
        public string? Comment { get; set; }
        public DateTime? ReviewDate { get; set; }
    }

    public sealed class ReviewResult
    {
        public bool Success { get; set; }
        public string Reason { get; set; } = "";
        public int? ReviewId { get; set; }
    }

    public sealed class FreeSlot
    {
        public int AvailabilityId { get; set; }
        public string Time { get; set; } = "";
    }
}
