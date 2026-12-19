using CarsService.Api.Admin;
using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Provider;

[ApiController]
[Route("api/provider")]
public sealed class ProviderController : ControllerBase
{
    private readonly ProviderDb _db;
    private readonly ICurrentUserService _users;

    public ProviderController(ProviderDb db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    private int MeId => _users.Get().Id;

    [Authorize(Policy = Policies.Provider)]
    [HttpGet("profile")]
    public async Task<IActionResult> GetProfile() =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_GetProfile", new { provider_id = MeId }));

    [Authorize(Policy = Policies.Provider)]
    [HttpPut("profile")]
    public async Task<IActionResult> UpdateProfile([FromBody] ProviderProfileRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.ServiceName)
            || string.IsNullOrWhiteSpace(request.PhoneNumber)
            || string.IsNullOrWhiteSpace(request.ServiceAddress))
            return BadRequest(new { message = "Store name, phone number and address are required.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_UpdateProfile", new
        {
            provider_id = MeId,
            service_name = request.ServiceName.Trim(),
            phone_number = request.PhoneNumber.Trim(),
            service_address = request.ServiceAddress.Trim(),
            category_id = request.CategoryId,
            description = request.Description,
            logo_url = request.LogoUrl
        }));
    }

    [Authorize(Policy = Policies.Provider)]
    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboard() =>
        ToResult(await _db.SetsAsync("dbo.usp_StoreOwner_GetDashboard", new { provider_id = MeId },
            new ResultSet("summary", SingleRow: true),
            new ResultSet("bookings")));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("services")]
    public async Task<IActionResult> ListServices() =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_ListServices", new { provider_id = MeId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("services")]
    public async Task<IActionResult> CreateService([FromBody] ServiceRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest(new { message = "Enter the service name.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_CreateService", new
        {
            provider_id = MeId,
            name = request.Name.Trim(),
            description = request.Description,
            price = request.Price,
            duration = request.Duration,
            category_id = request.CategoryId
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPut("services/{serviceId:int}")]
    public async Task<IActionResult> UpdateService(int serviceId, [FromBody] ServiceRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            return BadRequest(new { message = "Enter the service name.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_UpdateService", new
        {
            provider_id = MeId,
            service_id = serviceId,
            name = request.Name.Trim(),
            description = request.Description,
            price = request.Price,
            duration = request.Duration,
            category_id = request.CategoryId
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpDelete("services/{serviceId:int}")]
    public async Task<IActionResult> DeleteService(int serviceId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_DeleteService", new { provider_id = MeId, service_id = serviceId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("centers")]
    public async Task<IActionResult> ListCenters() =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_ListCenters", new { provider_id = MeId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("centers")]
    public async Task<IActionResult> CreateCenter([FromBody] CenterRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.CenterName)
            || string.IsNullOrWhiteSpace(request.ContactInfo)
            || string.IsNullOrWhiteSpace(request.Street)
            || string.IsNullOrWhiteSpace(request.City)
            || string.IsNullOrWhiteSpace(request.Area))
            return BadRequest(new { message = "Center name, phone, street, city and area are required.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_CreateCenter", new
        {
            provider_id = MeId,
            center_name = request.CenterName.Trim(),
            contact_info = request.ContactInfo.Trim(),
            street = request.Street.Trim(),
            city = request.City.Trim(),
            area = request.Area.Trim(),
            unit_number = request.UnitNumber
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPut("centers/{centerId:int}")]
    public async Task<IActionResult> UpdateCenter(int centerId, [FromBody] CenterRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.CenterName)
            || string.IsNullOrWhiteSpace(request.ContactInfo)
            || string.IsNullOrWhiteSpace(request.Street)
            || string.IsNullOrWhiteSpace(request.City)
            || string.IsNullOrWhiteSpace(request.Area))
            return BadRequest(new { message = "Center name, phone, street, city and area are required.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_UpdateCenter", new
        {
            provider_id = MeId,
            center_id = centerId,
            center_name = request.CenterName.Trim(),
            contact_info = request.ContactInfo.Trim(),
            street = request.Street.Trim(),
            city = request.City.Trim(),
            area = request.Area.Trim(),
            unit_number = request.UnitNumber
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpDelete("centers/{centerId:int}")]
    public async Task<IActionResult> DeleteCenter(int centerId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_DeleteCenter", new { provider_id = MeId, center_id = centerId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("mechanics")]
    public async Task<IActionResult> ListMechanics([FromQuery] int? centerId) =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_ListMechanics", new { provider_id = MeId, center_id = centerId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("mechanics")]
    public async Task<IActionResult> CreateMechanic([FromBody] MechanicRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.MechanicName)
            || string.IsNullOrWhiteSpace(request.NationalId)
            || request.CenterId <= 0)
            return BadRequest(new { message = "Mechanic name, national id and center are required.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_CreateMechanic", new
        {
            provider_id = MeId,
            center_id = request.CenterId,
            mechanic_name = request.MechanicName.Trim(),
            specialization = request.Specialization,
            national_id = request.NationalId.Trim(),
            mechanic_address = request.MechanicAddress
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPut("mechanics/{mechanicId:int}")]
    public async Task<IActionResult> UpdateMechanic(int mechanicId, [FromBody] MechanicRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.MechanicName) || request.CenterId <= 0)
            return BadRequest(new { message = "Mechanic name and center are required.", reason = "REQUIRED_FIELDS" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_UpdateMechanic", new
        {
            provider_id = MeId,
            mechanic_id = mechanicId,
            center_id = request.CenterId,
            mechanic_name = request.MechanicName.Trim(),
            specialization = request.Specialization,
            mechanic_address = request.MechanicAddress
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpDelete("mechanics/{mechanicId:int}")]
    public async Task<IActionResult> DeleteMechanic(int mechanicId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_DeleteMechanic", new { provider_id = MeId, mechanic_id = mechanicId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("availability")]
    public async Task<IActionResult> ListAvailability([FromQuery] DateTime? from, [FromQuery] DateTime? to) =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_ListAvailability", new
        {
            provider_id = MeId,
            from_date = from?.Date,
            to_date = to?.Date
        }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("availability")]
    public async Task<IActionResult> AddAvailabilitySlot([FromBody] AvailabilitySlotRequest request)
    {
        if (!DateTime.TryParse(request.Date, out var date))
            return BadRequest(new { message = "Send the date as yyyy-mm-dd.", reason = "INVALID_DATE" });
        if (!TimeSpan.TryParse(request.AvailableTime, out var time))
            return BadRequest(new { message = "Send the time as hh:mm.", reason = "INVALID_TIME" });

        return ToResult(await _db.RowAsync("dbo.usp_StoreOwner_AddAvailabilitySlot", new
        {
            provider_id = MeId,
            date = date.Date,
            available_time = time
        }));
    }

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpDelete("availability/{slotId:int}")]
    public async Task<IActionResult> DeleteAvailabilitySlot(int slotId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_DeleteAvailabilitySlot",
            new { provider_id = MeId, availability_id = slotId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("bookings")]
    public async Task<IActionResult> ListBookings([FromQuery] string? status) =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_ListBookings", new
        {
            provider_id = MeId,
            status = string.IsNullOrWhiteSpace(status) ? null : status
        }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("bookings/{bookingId:int}")]
    public async Task<IActionResult> GetBooking(int bookingId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_GetBooking", new { provider_id = MeId, booking_id = bookingId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("bookings/{bookingId:int}/accept")]
    public async Task<IActionResult> AcceptBooking(int bookingId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_AcceptBooking", new { provider_id = MeId, booking_id = bookingId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("bookings/{bookingId:int}/reject")]
    public async Task<IActionResult> RejectBooking(int bookingId, [FromBody] RejectBookingRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_RejectBooking", new
        {
            provider_id = MeId,
            booking_id = bookingId,
            reason = request.Reason
        }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("bookings/{bookingId:int}/start")]
    public async Task<IActionResult> StartBooking(int bookingId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_StartBooking", new { provider_id = MeId, booking_id = bookingId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpPost("bookings/{bookingId:int}/complete")]
    public async Task<IActionResult> CompleteBooking(int bookingId) =>
        ToResult(await _db.RowAsync("dbo.usp_StoreOwner_CompleteBooking", new { provider_id = MeId, booking_id = bookingId }));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("reviews")]
    public async Task<IActionResult> ListReviews() =>
        ToResult(await _db.SetsAsync("dbo.usp_StoreOwner_ListReviews", new { provider_id = MeId },
            new ResultSet("reviews"),
            new ResultSet("summary", SingleRow: true)));

    [Authorize(Policy = Policies.ApprovedProvider)]
    [HttpGet("schedule")]
    public async Task<IActionResult> GetDaySchedule([FromQuery] DateTime? date) =>
        ToResult(await _db.ListAsync("dbo.usp_StoreOwner_GetDaySchedule", new
        {
            provider_id = MeId,
            date = date?.Date
        }));

    private IActionResult ToResult(DbOutcome outcome)
    {
        if (outcome.Ok) return Ok(outcome.Data);

        var reason = outcome.Reason ?? "FAILED";
        var (status, message) = Describe(reason);
        return StatusCode(status, new { message, reason });
    }

    private static (int Status, string Message) Describe(string reason) => reason switch
    {
        "UNKNOWN_PROVIDER" => (404, "Store not found."),
        "UNKNOWN_CENTER" => (404, "Center not found."),
        "UNKNOWN_MECHANIC" => (404, "Mechanic not found."),
        "UNKNOWN_SERVICE" => (404, "Service not found."),
        "UNKNOWN_BOOKING" => (404, "Booking not found."),
        "UNKNOWN_SLOT" => (404, "This time slot was not found."),
        "NOT_FOUND" => (404, "Not found."),
        "UNKNOWN_CATEGORY" => (400, "Choose a store type from the list."),
        "INVALID_STATE" => (409, "This cannot be done in the current booking status."),
        "HAS_ACTIVE_BOOKINGS" => (409, "This center still has active bookings, so it cannot be closed."),
        "SLOT_EXISTS" => (409, "This slot is already on your availability."),
        "SLOT_BOOKED" => (409, "This slot is booked by a customer, so it cannot be deleted."),
        "NATIONAL_ID_TAKEN" => (409, "Another mechanic already uses this national id."),
        "DATE_IN_PAST" => (400, "The date is in the past."),
        "INVALID_PRICE" => (400, "The price cannot be negative."),
        "REASON_REQUIRED" => (400, "Write the reason for rejecting the booking."),
        "REQUIRED_FIELDS" => (400, "Fill in the required fields."),
        "INVALID_DATE" => (400, "Send the date as yyyy-mm-dd."),
        "INVALID_TIME" => (400, "Send the time as hh:mm."),
        _ => (400, reason)
    };
}
