using System.Net.Mail;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Auth;

/// <summary>What the store owner sign-up form sends (JSON, camelCase).</summary>
public sealed record ProviderRegisterRequest(
    string ServiceName,
    string Email,
    string Password,
    string PhoneNumber,
    string ServiceAddress,
    int CategoryId,
    string? Description);

public sealed record ProviderLoginRequest(string Email, string Password);

/// <summary>
/// Store owner sign-up and login (Person 4).
/// After sign-up the store is "Pending" until an admin approves it. A store that is
/// Pending / Rejected / Suspended can still log in to see its status and the reason,
/// but it does not appear to customers and it cannot do working-store actions
/// (those use [Authorize(Policy = Policies.ApprovedProvider)]).
/// </summary>
[ApiController]
[Route("api/auth/provider")]
public sealed class ProviderAuthController : ControllerBase
{
    private const string WrongLogin = "Email or password is incorrect.";
    private const int MinPasswordLength = 8;

    private readonly ProviderAccountDb _db;
    private readonly IPasswordHasher _passwords;
    private readonly IJwtTokenService _tokens;
    private readonly ICurrentUserService _users;

    public ProviderAuthController(ProviderAccountDb db, IPasswordHasher passwords, IJwtTokenService tokens, ICurrentUserService users)
    {
        _db = db;
        _passwords = passwords;
        _tokens = tokens;
        _users = users;
    }

    /// <summary>The store types for the sign-up form: [ { categoryId, categoryName } ]</summary>
    [AllowAnonymous]
    [HttpGet("categories")]
    public async Task<IActionResult> Categories() => Ok(await _db.ListCategoriesAsync());

    /// <summary>
    /// RegisterStoreOwner. Body: { serviceName, email, password, phoneNumber, serviceAddress, categoryId, description }
    /// Answer (201): { token, expiresAt, provider: { providerId, serviceName, email, approvalStatus: "Pending" }, message }
    /// The store owner is signed in at once (to follow the request), but waits for an admin to approve.
    /// </summary>
    [AllowAnonymous]
    [HttpPost("register")]
    public async Task<IActionResult> Register([FromBody] ProviderRegisterRequest r)
    {
        var problem = Check(r);
        if (problem is not null) return BadRequest(new { message = problem });

        var email = r.Email.Trim().ToLowerInvariant();
        var (ok, reason, providerId) = await _db.RegisterAsync(
            r.ServiceName.Trim(), email, _passwords.Hash(r.Password), r.PhoneNumber.Trim(),
            r.ServiceAddress.Trim(), r.CategoryId, string.IsNullOrWhiteSpace(r.Description) ? null : r.Description.Trim());

        if (!ok)
        {
            return reason switch
            {
                "EMAIL_TAKEN" => Conflict(new { message = "This email already has a store account.", reason }),
                "UNKNOWN_CATEGORY" => BadRequest(new { message = "Choose a store type from the list.", reason }),
                _ => BadRequest(new { message = "Could not create the account.", reason })
            };
        }

        var token = _tokens.CreateToken(UserRole.Provider, providerId!.Value, r.ServiceName.Trim(), email);
        return StatusCode(StatusCodes.Status201Created, new
        {
            token = token.Token,
            expiresAt = token.ExpiresAt,
            provider = new { providerId, serviceName = r.ServiceName.Trim(), email, approvalStatus = "Pending" },
            message = "Your store was registered and is waiting for admin approval."
        });
    }

    /// <summary>
    /// LoginStoreOwner. Body: { email, password }
    /// Answer: { token, expiresAt, provider: { providerId, serviceName, email, approvalStatus, rejectionReason, suspensionReason } }
    /// 5 wrong passwords in a row lock the account for 15 minutes (423).
    /// </summary>
    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] ProviderLoginRequest r)
    {
        if (string.IsNullOrWhiteSpace(r.Email) || string.IsNullOrEmpty(r.Password))
            return BadRequest(new { message = "Enter your email and password." });

        var store = await _db.GetLoginInfoAsync(r.Email);
        if (store is null) return Unauthorized(new { message = WrongLogin });

        if (store.LockedUntil is { } until && until > DateTime.Now)
            return Locked(until);

        if (!_passwords.Verify(r.Password, store.PasswordHash))
        {
            var lockedNow = await _db.RecordLoginResultAsync(store.ProviderId, success: false);
            if (lockedNow is { } l && l > DateTime.Now) return Locked(l);
            return Unauthorized(new { message = WrongLogin });
        }

        await _db.RecordLoginResultAsync(store.ProviderId, success: true);

        var token = _tokens.CreateToken(UserRole.Provider, store.ProviderId, store.ServiceName, store.Email);
        return Ok(new
        {
            token = token.Token,
            expiresAt = token.ExpiresAt,
            provider = new
            {
                store.ProviderId,
                store.ServiceName,
                store.Email,
                store.ApprovalStatus,
                store.RejectionReason,
                store.SuspensionReason
            }
        });
    }

    /// <summary>
    /// The signed-in store's status right now (the page shows "waiting for approval" / "rejected: reason" / ...).
    /// Answer: { providerId, serviceName, approvalStatus, rejectionReason, suspensionReason, approvedAt, suspendedAt }
    /// </summary>
    [Authorize(Policy = Policies.Provider)]
    [HttpGet("status")]
    public async Task<IActionResult> Status()
    {
        var status = await _db.GetStatusAsync(_users.Get().Id);
        return status is null ? NotFound(new { message = "Store not found." }) : Ok(status);
    }

    // ------------------------------------------------------------------

    private IActionResult Locked(DateTime until)
    {
        var minutes = Math.Max(1, (int)Math.Ceiling((until - DateTime.Now).TotalMinutes));
        return StatusCode(StatusCodes.Status423Locked, new
        {
            message = $"Too many wrong passwords. Try again in {minutes} minute(s).",
            lockedUntil = until
        });
    }

    private static string? Check(ProviderRegisterRequest r)
    {
        if (string.IsNullOrWhiteSpace(r.ServiceName)) return "Enter the store name.";
        if (r.ServiceName.Trim().Length > 100) return "The store name is too long (100 letters at most).";
        if (string.IsNullOrWhiteSpace(r.Email) || !MailAddress.TryCreate(r.Email.Trim(), out _)) return "Enter a valid email.";
        if (r.Email.Trim().Length > 150) return "The email is too long.";
        if (string.IsNullOrEmpty(r.Password) || r.Password.Length < MinPasswordLength)
            return $"The password must be at least {MinPasswordLength} characters.";
        if (string.IsNullOrWhiteSpace(r.PhoneNumber) || r.PhoneNumber.Trim().Length is < 7 or > 20
            || !r.PhoneNumber.Trim().All(c => char.IsDigit(c) || c == '+'))
            return "Enter a valid phone number.";
        if (string.IsNullOrWhiteSpace(r.ServiceAddress)) return "Enter the store address.";
        if (r.ServiceAddress.Trim().Length > 150) return "The address is too long (150 letters at most).";
        if (r.CategoryId <= 0) return "Choose a store type.";
        if (r.Description?.Length > 500) return "The description is too long (500 letters at most).";
        return null;
    }
}
