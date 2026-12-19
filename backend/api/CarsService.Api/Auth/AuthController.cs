using CarsService.Api.Admin;
using CarsService.Api.Customer;
using CarsService.Api.Requests;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
namespace CarsService.Api.Auth;

using System.Xml.Linq;
using CarsService.Api.Chat;
using CarsService.Api.Customer;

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
    private const string NotActive = "This account is not active. Contact support for help.";
    private readonly AdminDb _admins;

    private readonly CustomerDb _db;
    private readonly IPasswordHasher password_Hasher;
    private readonly IJwtTokenService _tokens;
    private readonly ICurrentUserService _users;

    public AuthController(AdminDb admins,CustomerDb db, IPasswordHasher passwords, IJwtTokenService tokens, ICurrentUserService users)
    {
        _admins = admins;
        password_Hasher = passwords;
        _tokens = tokens;
        _users = users;
        _db = db;
    }

    /// <summary>
    /// StoreAdmin. Body: { "email": "...", "password": "..." }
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
        if (admin is null || !password_Hasher.Verify(request.Password, admin.PasswordHash))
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
    [AllowAnonymous]
    [HttpPost("customer/login")]
    public IActionResult CustomerLogin([FromBody] LoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrEmpty(request.Password))
            return BadRequest(new { message = "Enter your email and password." });
        var customer = _db.getCustomerInfoByEmail(request.Email);
        if (customer is null || !password_Hasher.Verify(request.Password, customer["password_hash"].ToString()))
            return Unauthorized(new { message = WrongLogin });
        
        var customer_id = (int)customer["customerId"];
        var customer_name = customer["name"].ToString();
        var customer_email = customer["email"].ToString();

        var token = _tokens.CreateToken(UserRole.Customer, customer_id, customer_name, customer_email);
        return Ok(new
        {
            success = true,
            message = "Login was done succesfully",
            token = token.Token,
            expiresAt = token.ExpiresAt,
            customer = new { customer_id, customer_name, customer_email }
        });
    }

    [AllowAnonymous]
    [HttpPost("stores/login")]
    public IActionResult StoresLogin([FromBody] LoginRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || string.IsNullOrEmpty(request.Password))
            return BadRequest(new { message = "Enter your email and password." });
        var store = _db.getStoresInfoByEmail(request.Email);
        
        if (store is null || !password_Hasher.Verify(request.Password, store["service_password_hash"].ToString()))
            return Unauthorized(new { message = WrongLogin });
        
        if (store is null || store["account_status"].ToString() != "Active")
        {
            return Unauthorized(new { message = NotActive });
        }


        var store_id = (int)store["providerId"];
        var store_name = store["service_name"].ToString();
        var store_email = store["service_email"].ToString();

        var token = _tokens.CreateToken(UserRole.Provider, store_id, store_name, store_email);
        return Ok(new
        {
            success = true,
            message = "Login was done succesfully",
            token = token.Token,
            expiresAt = token.ExpiresAt,
            store = new { store_id, store_name, store_email  }
        });
    }

    [HttpPost("customer/register")]
    public IActionResult Register([FromBody] RegisterRequest request)
    {
        var name = request.Name;
        var email = request.Email;
        var hashed_password = password_Hasher.Hash(request.Password);
        var phone = request.Phone;
        var result = _db.IsEmailRegistered(email);

        if (_db.IsPhoneNumberRegistered(phone) && _db.IsEmailRegistered(email))
        {
            return Ok(new
            {
                success = false,
                message = "email and phone number already registered",
            });
        }
        else if (_db.IsPhoneNumberRegistered(phone))
        {
            return Ok(new
            {
                success = false,
                message = "phone number already registered",
            });
        }
        else if (_db.IsEmailRegistered(email))
        {
            return Ok(new
            {
                success = false,
                message = "email already registered",
            });
        }
        var isExecuted = _db.RegisterCustomer(name, email, phone, hashed_password);
        if (isExecuted)
        {
            var customerId = _db.GetCustomerIdByEmail(email);
            var token = _tokens.CreateToken(
                UserRole.Customer,
                customerId,
                name,
                email
            );
            return Ok(new
            {
                success = true,
                message = "User registered successfully",
                token = token.Token,
                expiresAt = token.ExpiresAt,
                customer = new
                {
                    customerId,
                    name,
                    email
                }
            });
        } else
        {
            return Ok(new
            {
                success = false,
                message = "failed to reguster the user"
            });
        }
        
    }
    [HttpPost("stores/register")]
    public IActionResult Stores_Register([FromBody] StoreRegisterRequest request)
    {
        bool isEmailRegistered = _db.IsStoreEmailRegistered(request.Email);
        bool isPhoneRegistered = _db.IsStorePhoneNumberRegistered(request.Phone);
        Console.WriteLine(isEmailRegistered);
        Console.WriteLine(isPhoneRegistered);
        if (isEmailRegistered && isPhoneRegistered)
        {
            return Ok(new
            {
                success = false,
                message = "email and phone number already registered",
            });
        }
        else if (isPhoneRegistered)
        {
            return Ok(new
            {
                success = false,
                message = "phone number already registered",
            });
        }
        else if (isEmailRegistered)
        {
            return Ok(new
            {
                success = false,
                message = "email already registered",
            });
        }
        var hashed_password = password_Hasher.Hash(request.Password);
        var category_id = _db.getCategoryIdByName(request.ServiceCategory);
        if (category_id == 0)
        {
            return Ok(new
            {
                success = false,
                message = "Service category not found",
            });
        }
        var isExecuted = _db.RegisterStore(request.Name, request.Email, request.Phone, hashed_password, request.ServiceAddress, category_id);
        if (isExecuted)
        {
            return Ok(new {success = true,
                message = "Store register request was sent successfully"
            });
        } else
        {
            return Ok(new
            {
                success = false,
                message = "failed to send the store register request"
            });
        }
    }


    /// <summary>Who is signed in: { role, id, name }. Works for every role.</summary>
    [Authorize]
    [HttpGet("me")]
    public IActionResult Me()
    {
        var me = _users.Get();
        return Ok(new { role = me.SqlUserType, id = me.Id, name = me.Name });
    }

   
}
