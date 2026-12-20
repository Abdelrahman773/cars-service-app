using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Browse;

/// <summary>
/// Where each branch is on the map (Location.latitude / Location.longitude) and its photo version.
///   GET /api/provider/centers/map                  my branches with their place and photo
///   PUT /api/provider/centers/{centerId}/location  { latitude, longitude } set the place (null, null = clear)
///   GET /api/customer/browse/centers-map           every open branch of every approved store (map, distance, directions)
/// </summary>
[ApiController]
public sealed class StoreMapController : ControllerBase
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _users;

    public StoreMapController(IDbConnectionFactory db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    private const string CenterSql = """
        SELECT sc.center_id AS CenterId, sc.provider_id AS ProviderId, sc.center_name AS CenterName,
               p.service_name AS StoreName,
               l.street AS Street, l.area AS Area, l.city AS City,
               l.latitude AS Latitude, l.longitude AS Longitude,
               (SELECT DATEDIFF_BIG(SECOND, '2000-01-01', ph.updated_at) FROM dbo.Photo AS ph
                 WHERE ph.owner_type = 'Center' AND ph.owner_id = sc.center_id) AS PhotoVersion
        FROM dbo.Service_Center AS sc
        JOIN dbo.Service_Provider AS p ON p.provider_id = sc.provider_id
        OUTER APPLY (
            SELECT TOP (1) street, area, city, latitude, longitude FROM dbo.Location
            WHERE center_id = sc.center_id
            ORDER BY is_primary DESC, location_id
        ) AS l
        """;

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("api/provider/centers/map")]
    public async Task<IActionResult> MyCenters()
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<CenterPlace>(CenterSql + """

            WHERE sc.provider_id = @P AND sc.is_active = 1
            ORDER BY sc.center_id;
            """, new { P = _users.Get().Id });
        return Ok(rows);
    }

    public sealed record LocationRequest(decimal? Latitude, decimal? Longitude);

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPut("api/provider/centers/{centerId:int}/location")]
    public async Task<IActionResult> SetLocation(int centerId, [FromBody] LocationRequest request)
    {
        var clear = request.Latitude is null && request.Longitude is null;
        if (!clear)
        {
            if (request.Latitude is null || request.Longitude is null
                || request.Latitude is < -90 or > 90 || request.Longitude is < -180 or > 180)
                return BadRequest(new { message = "Pick the place on the map.", reason = "INVALID_LOCATION" });
        }

        using var conn = _db.Create();
        var owns = await conn.ExecuteScalarAsync<int>(
            "SELECT COUNT(*) FROM dbo.Service_Center WHERE center_id = @C AND provider_id = @P;",
            new { C = centerId, P = _users.Get().Id });
        if (owns == 0)
            return NotFound(new { message = "This branch is not yours.", reason = "UNKNOWN_CENTER" });

        var updated = await conn.ExecuteAsync("""
            UPDATE dbo.Location
               SET latitude = @Lat, longitude = @Lng
             WHERE location_id = (SELECT TOP (1) location_id FROM dbo.Location
                                  WHERE center_id = @C ORDER BY is_primary DESC, location_id);
            """, new
        {
            C = centerId,
            Lat = request.Latitude is null ? (decimal?)null : Math.Round(request.Latitude.Value, 6),
            Lng = request.Longitude is null ? (decimal?)null : Math.Round(request.Longitude.Value, 6),
        });
        if (updated == 0)
            return Conflict(new { message = "Add the branch address first.", reason = "NO_ADDRESS" });

        return Ok(new { success = true, centerId, request.Latitude, request.Longitude });
    }

    [Authorize(Policy = Policies.Customer)]
    [HttpGet("api/customer/browse/centers-map")]
    public async Task<IActionResult> AllCenters()
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<CenterPlace>(CenterSql + """

            WHERE sc.is_active = 1 AND p.is_deleted = 0 AND p.approval_status = 'Approved'
            ORDER BY sc.provider_id, sc.center_id;
            """);
        return Ok(rows);
    }

    public sealed class CenterPlace
    {
        public int CenterId { get; set; }
        public int ProviderId { get; set; }
        public string CenterName { get; set; } = "";
        public string StoreName { get; set; } = "";
        public string? Street { get; set; }
        public string? Area { get; set; }
        public string? City { get; set; }
        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }
        public long? PhotoVersion { get; set; }
    }
}
