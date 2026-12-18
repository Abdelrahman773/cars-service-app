using CarsService.Api.Admin;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Auth;

/// <summary>
/// Sign-in endpoints. Admin login is here (Person 4).
/// Store owner sign-up / login: ProviderAuthController.cs (Person 4).
/// Customer login/register go in this same controller (login teammate),
/// using the same IPasswordHasher and IJwtTokenService. See the example at the bottom.
/// </summary>
[ApiController]
[Route("api/auth")]
public sealed class AuthController : ControllerBase
{
    private const string WrongLogin = "Email or password is incorrect.";

    private readonly AdminDb _admins;
    private readonly IPasswordHasher _passwords;
    private readonly IJwtTokenService _tokens;
    private readonly ICurrentUserService _users;

    public AuthController(AdminDb admins, IPasswordHasher passwords, IJwtTokenService tokens, ICurrentUserService users)
    {
        _admins = admins;
        _passwords = passwords;
        _tokens = tokens;
        _users = users;
    }

    /// <summary>
    /// LoginAdmin. Body: { "email": "...", "password": "..." }
    /// Answer: { token, expiresAt, admin: { administratorId, adminName, email, isSuperAdmin } }
    /// The front end then sends:  Authorization: Bearer {token}
    /// </summary>
    [AllowAnonymous]
    [HttpPost("admin/login")]
    public async Task<IActionResult> AdminLogin([FromBody] LoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrEmpty(request.Password))
            return BadRequest(new { message = "Enter your email and password." });

        var admin = await _admins.GetAdminLoginInfoAsync(request.Email);

        // Same message whether the email or the password is wrong
        if (admin is null || !_passwords.Verify(request.Password, admin.PasswordHash))
            return Unauthorized(new { message = WrongLogin });

        if (!admin.IsActive)
            return StatusCode(StatusCodes.Status403Forbidden, new { message = "This admin account is turned off." });

        var token = _tokens.CreateToken(UserRole.Admin, admin.AdministratorId, admin.AdminName, admin.Email);

        return Ok(new
        {
            token = token.Token,
            expiresAt = token.ExpiresAt,
            admin = new { admin.AdministratorId, admin.AdminName, admin.Email, admin.IsSuperAdmin }
        });
    }

    /// <summary>Who is signed in: { role, id, name }. Works for every role.</summary>
    [Authorize]
    [HttpGet("me")]
    public IActionResult Me()
    {
        var me = _users.Get();
        return Ok(new { role = me.SqlUserType, id = me.Id, name = me.Name });
    }

    // ==================================================================
    // FOR THE LOGIN / REGISTER TEAMMATE: customer login should look like this.
    // ==================================================================
    // [AllowAnonymous]
    // [HttpPost("customer/login")]
    // public async Task<IActionResult> CustomerLogin([FromBody] LoginRequest request)
    // {
    //     // 1) read the customer by email (a procedure that returns customer_id, name,
    //     //    password_hash, is_deleted, failed_login_attempts, locked_until)
    //     // 2) if locked_until > now        -> 423 / "Account locked, try again later"
    //     // 3) if !_passwords.Verify(request.Password, customer.PasswordHash)
    //     //       -> add 1 to failed_login_attempts (lock 15 min after 5) and return Unauthorized(WrongLogin)
    //     // 4) reset failed_login_attempts to 0
    //     // 5) var token = _tokens.CreateToken(UserRole.Customer, customer.CustomerId, customer.Name, customer.Email);
    //     // 6) return Ok(new { token = token.Token, expiresAt = token.ExpiresAt, customer = new { ... } });
    // }
    //
    // Register: store _passwords.Hash(request.Password) in Customer.password_hash (never the password).
}
