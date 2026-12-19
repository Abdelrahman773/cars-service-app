using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Customer;

[ApiController]
[Route("api/customer")]
[Authorize(Policy = Policies.Customer)]
public sealed class CustomerController : ControllerBase
{
    private readonly CustomerOperationsDb _db;
    private readonly ICurrentUserService _users;

    public CustomerController(CustomerOperationsDb db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    private int MeId => _users.Get().Id;

    [HttpGet("vehicles")]
    public async Task<IActionResult> ListVehicles() => Ok(await _db.ListVehiclesAsync(MeId));

    [HttpPost("vehicles")]
    public async Task<IActionResult> CreateVehicle([FromBody] VehicleRequest request)
    {
        var result = await _db.InsertVehicleAsync(MeId, request.Brand, request.Model,
            request.PublishYear, request.VehicleNumber, request.VehicleCharacter);

        return result.Status == "OK"
            ? StatusCode(StatusCodes.Status201Created, result.Row)
            : ToResult(result.Status);
    }

    [HttpPut("vehicles/{vehicleId:int}")]
    public async Task<IActionResult> UpdateVehicle(int vehicleId, [FromBody] VehicleRequest request)
    {
        var result = await _db.UpdateVehicleAsync(MeId, vehicleId, request.Brand, request.Model,
            request.PublishYear, request.VehicleNumber, request.VehicleCharacter);

        return result.Status == "OK" ? Ok(result.Row) : ToResult(result.Status);
    }

    [HttpDelete("vehicles/{vehicleId:int}")]
    public async Task<IActionResult> DeleteVehicle(int vehicleId) =>
        ToResult(await _db.DeleteVehicleAsync(MeId, vehicleId));

    [HttpGet("bookings")]
    public async Task<IActionResult> ListBookings() => Ok(await _db.ListBookingsAsync(MeId));

    [HttpPost("bookings")]
    public async Task<IActionResult> CreateBooking([FromBody] BookingCreateRequest request)
    {
        if (request.VehicleId <= 0 || request.ServiceId <= 0)
            return BadRequest(new { message = "Choose a car and a service.", reason = "REQUIRED_FIELDS" });
        if (request.ScheduledDate == default)
            return BadRequest(new { message = "Send the date as yyyy-mm-dd.", reason = "INVALID_DATE" });
        if (request.ScheduledTime == default)
            return BadRequest(new { message = "Send the time as hh:mm.", reason = "INVALID_TIME" });

        var result = await _db.CreateBookingAsync(MeId, request.VehicleId, request.ServiceId,
            request.CenterId, request.ScheduledDate.Date, request.ScheduledTime.TimeOfDay);

        return ToResult(result);
    }

    [HttpPost("bookings/{bookingId:int}/cancel")]
    public async Task<IActionResult> CancelBooking(int bookingId) =>
        ToResult(await _db.CancelBookingAsync(MeId, bookingId));

    [HttpGet("providers")]
    public async Task<IActionResult> ListProviders([FromQuery] int? categoryId, [FromQuery] string? city) =>
        Ok(await _db.ListProvidersAsync(categoryId, city));

    [HttpGet("providers/{providerId:int}/availability")]
    public async Task<IActionResult> GetAvailability(int providerId, [FromQuery] int? serviceId, [FromQuery] DateTime? date) =>
        Ok(await _db.ListAsync("dbo.GetAvailabilityByProvider", new
        {
            ProviderID = providerId,
            Date = date?.Date ?? DateTime.Today
        }));

    [HttpGet("reviews")]
    public async Task<IActionResult> ListReviews() =>
        Ok(await _db.ListAsync("dbo.GetReviewsByCustomer", new { CustomerID = MeId }));

    [HttpPost("bookings/{bookingId:int}/review")]
    public IActionResult CreateReview(int bookingId) => NoProcedure("writing a review");

    [HttpGet("complaints")]
    public async Task<IActionResult> ListComplaints() =>
        Ok(await _db.ListAsync("dbo.GetComplaintsByCustomer", new { CustomerID = MeId }));

    [HttpPost("complaints")]
    public IActionResult CreateComplaint() => NoProcedure("opening a complaint");

    private IActionResult ToResult(Dictionary<string, object?> row)
    {
        if (row.TryGetValue("success", out var success) && success is bool ok && !ok)
        {
            var reason = row.TryGetValue("reason", out var value) ? value?.ToString() ?? "FAILED" : "FAILED";
            return ToResult(reason);
        }
        return Ok(row);
    }

    private IActionResult ToResult(string reason)
    {
        var (status, message) = Describe(reason);
        return StatusCode(status, new { message, reason });
    }

    private static (int Status, string Message) Describe(string reason) => reason switch
    {
        "NOT_FOUND" => (404, "Not found."),
        "UNKNOWN_VEHICLE" => (404, "That car is not on your account."),
        "UNKNOWN_SERVICE" => (404, "That service was not found."),
        "UNKNOWN_BOOKING" => (404, "Booking not found."),
        "NO_CENTER" => (400, "This workshop has no active center to book at."),
        "INVALID_STATE" => (409, "This booking cannot be changed in its current status."),
        "HAS_BOOKINGS" => (409, "This car has bookings, so it cannot be deleted."),
        "DUPLICATE_PLATE" => (409, "This plate number is already on another car."),
        "REQUIRED_FIELDS" => (400, "Fill in the required fields."),
        "INVALID_DATE" => (400, "Send the date as yyyy-mm-dd."),
        "INVALID_TIME" => (400, "Send the time as hh:mm."),
        _ => (400, reason)
    };

    private IActionResult NoProcedure(string what) =>
        NotFound(new
        {
            message = $"There is no stored procedure for {what} yet, so the API has nothing to return for it.",
            reason = "NO_PROCEDURE"
        });
}
