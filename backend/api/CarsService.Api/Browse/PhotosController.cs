using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Browse;

/// <summary>
/// Photos kept in the database (table Photo): one per customer, store and branch (center).
///   GET    /api/photos/{customer|store|center}/{id}   the picture itself (anyone may see it, so &lt;img src&gt; works)
///   GET    /api/photos/me                              does the signed-in customer / store have a photo?
///   PUT    /api/photos/me            (form field "file") set or replace my photo
///   DELETE /api/photos/me                              remove my photo
///   PUT    /api/photos/center/{centerId}  (form "file") set a branch photo (the store owner of that branch)
///   DELETE /api/photos/center/{centerId}               remove a branch photo
/// The website makes the picture small before sending it; the server still checks the type and the size.
/// </summary>
[ApiController]
[Route("api/photos")]
public sealed class PhotosController : ControllerBase
{
    public const int MaxBytes = 2 * 1024 * 1024;

    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _users;

    public PhotosController(IDbConnectionFactory db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    private static string? OwnerType(string kind) => kind.ToLowerInvariant() switch
    {
        "customer" => "Customer",
        "store" or "provider" => "Provider",
        "center" => "Center",
        _ => null,
    };

    // ---------- read ----------

    [AllowAnonymous]
    [HttpGet("{kind}/{id:int}")]
    public async Task<IActionResult> Get(string kind, int id)
    {
        var owner = OwnerType(kind);
        if (owner is null) return NotFound();

        using var conn = _db.Create();
        var photo = await conn.QueryFirstOrDefaultAsync<PhotoRow>("""
            SELECT content AS Content, content_type AS ContentType, updated_at AS UpdatedAt
            FROM dbo.Photo WHERE owner_type = @Owner AND owner_id = @Id;
            """, new { Owner = owner, Id = id });
        if (photo is null) return NotFound();

        // the pages add ?v=<version>, so a new photo gets a new address and the old one can be cached
        Response.Headers.CacheControl = Request.Query.ContainsKey("v")
            ? "public, max-age=31536000, immutable"
            : "no-cache";
        return File(photo.Content, photo.ContentType);
    }

    [Authorize(Policy = Policies.CustomerOrProvider)]
    [HttpGet("me")]
    public async Task<IActionResult> Mine()
    {
        var me = _users.Get();
        var owner = me.Role == UserRole.Provider ? "Provider" : "Customer";
        using var conn = _db.Create();
        var version = await VersionAsync(conn, owner, me.Id);
        return Ok(new
        {
            kind = owner == "Provider" ? "store" : "customer",
            id = me.Id,
            hasPhoto = version is not null,
            version,
        });
    }

    // ---------- write ----------

    [Authorize(Policy = Policies.CustomerOrProvider)]
    [HttpPut("me")]
    [RequestSizeLimit(MaxBytes + 64 * 1024)]
    public async Task<IActionResult> SetMine(IFormFile? file)
    {
        var me = _users.Get();
        var owner = me.Role == UserRole.Provider ? "Provider" : "Customer";
        return await SaveAsync(owner, me.Id, file);
    }

    [Authorize(Policy = Policies.CustomerOrProvider)]
    [HttpDelete("me")]
    public async Task<IActionResult> DeleteMine()
    {
        var me = _users.Get();
        var owner = me.Role == UserRole.Provider ? "Provider" : "Customer";
        using var conn = _db.Create();
        await conn.ExecuteAsync("DELETE FROM dbo.Photo WHERE owner_type = @Owner AND owner_id = @Id;", new { Owner = owner, Id = me.Id });
        return Ok(new { success = true });
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPut("center/{centerId:int}")]
    [RequestSizeLimit(MaxBytes + 64 * 1024)]
    public async Task<IActionResult> SetCenter(int centerId, IFormFile? file)
    {
        if (!await OwnsCenterAsync(centerId))
            return NotFound(new { message = "This branch is not yours.", reason = "UNKNOWN_CENTER" });
        return await SaveAsync("Center", centerId, file);
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpDelete("center/{centerId:int}")]
    public async Task<IActionResult> DeleteCenter(int centerId)
    {
        if (!await OwnsCenterAsync(centerId))
            return NotFound(new { message = "This branch is not yours.", reason = "UNKNOWN_CENTER" });
        using var conn = _db.Create();
        await conn.ExecuteAsync("DELETE FROM dbo.Photo WHERE owner_type = 'Center' AND owner_id = @Id;", new { Id = centerId });
        return Ok(new { success = true });
    }

    // ---------- helpers ----------

    private async Task<bool> OwnsCenterAsync(int centerId)
    {
        using var conn = _db.Create();
        return await conn.ExecuteScalarAsync<int>(
            "SELECT COUNT(*) FROM dbo.Service_Center WHERE center_id = @C AND provider_id = @P;",
            new { C = centerId, P = _users.Get().Id }) > 0;
    }

    private async Task<IActionResult> SaveAsync(string owner, int ownerId, IFormFile? file)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new { message = "Choose a picture first.", reason = "NO_FILE" });
        if (file.Length > MaxBytes)
            return BadRequest(new { message = "The picture is bigger than 2 MB.", reason = "TOO_BIG" });

        byte[] bytes;
        using (var stream = new MemoryStream())
        {
            await file.CopyToAsync(stream);
            bytes = stream.ToArray();
        }

        // trust the bytes, not the file name: JPEG, PNG or WEBP only
        var type = Sniff(bytes);
        if (type is null)
            return BadRequest(new { message = "Use a JPG, PNG or WEBP picture.", reason = "BAD_TYPE" });

        using var conn = _db.Create();
        await conn.ExecuteAsync("""
            IF EXISTS (SELECT 1 FROM dbo.Photo WHERE owner_type = @Owner AND owner_id = @Id)
                UPDATE dbo.Photo
                   SET content = @Content, content_type = @Type, size_bytes = @Size, updated_at = SYSDATETIME()
                 WHERE owner_type = @Owner AND owner_id = @Id;
            ELSE
                INSERT INTO dbo.Photo (owner_type, owner_id, content, content_type, size_bytes, updated_at)
                VALUES (@Owner, @Id, @Content, @Type, @Size, SYSDATETIME());
            """, new { Owner = owner, Id = ownerId, Content = bytes, Type = type, Size = bytes.Length });

        var version = await VersionAsync(conn, owner, ownerId);
        return Ok(new { success = true, version, sizeBytes = bytes.Length });
    }

    private static Task<long?> VersionAsync(System.Data.IDbConnection conn, string owner, int id) =>
        conn.ExecuteScalarAsync<long?>("""
            SELECT DATEDIFF_BIG(SECOND, '2000-01-01', updated_at)
            FROM dbo.Photo WHERE owner_type = @Owner AND owner_id = @Id;
            """, new { Owner = owner, Id = id });

    private static string? Sniff(byte[] b)
    {
        if (b.Length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return "image/jpeg";
        if (b.Length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return "image/png";
        if (b.Length >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46
            && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) return "image/webp";
        return null;
    }

    public sealed class PhotoRow
    {
        public byte[] Content { get; set; } = Array.Empty<byte>();
        public string ContentType { get; set; } = "";
        public DateTime UpdatedAt { get; set; }
    }
}
