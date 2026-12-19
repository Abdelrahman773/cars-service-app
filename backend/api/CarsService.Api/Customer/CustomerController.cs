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
    public IActionResult ListVehicles() => NoProcedure("listing a customer's cars");

    [HttpPost("vehicles")]
    public IActionResult CreateVehicle() => NoProcedure("adding a car");

    [HttpPut("vehicles/{vehicleId:int}")]
    public IActionResult UpdateVehicle(int vehicleId) => NoProcedure("updating a car");

    [HttpDelete("vehicles/{vehicleId:int}")]
    public IActionResult DeleteVehicle(int vehicleId) => NoProcedure("deleting a car");

    [HttpGet("bookings")]
    public IActionResult ListBookings() => NoProcedure("listing a customer's bookings");

    [HttpPost("bookings")]
    public IActionResult CreateBooking() => NoProcedure("creating a booking");

    [HttpPost("bookings/{bookingId:int}/cancel")]
    public IActionResult CancelBooking(int bookingId) => NoProcedure("cancelling a booking");

    [HttpPost("bookings/{bookingId:int}/review")]
    public IActionResult CreateReview(int bookingId) => NoProcedure("writing a review");

    [HttpGet("providers")]
    public IActionResult ListProviders() => NoProcedure("listing workshops by category and city");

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

    [HttpGet("complaints")]
    public async Task<IActionResult> ListComplaints() =>
        Ok(await _db.ListAsync("dbo.GetComplaintsByCustomer", new { CustomerID = MeId }));

    [HttpPost("complaints")]
    public IActionResult CreateComplaint() => NoProcedure("opening a complaint");

    private IActionResult NoProcedure(string what) =>
        NotFound(new
        {
            message = $"There is no stored procedure for {what} yet, so the API has nothing to return for it.",
            reason = "NO_PROCEDURE"
        });
}
