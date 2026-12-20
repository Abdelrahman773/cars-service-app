using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Admin;

/// <summary>
/// Admin endpoints (Person 4). Only signed-in admins can call them.
/// Each action calls one procedure of DATABASE.sql (Part 3); the logged-in admin's id
/// is passed as @acting_admin_id, so nobody can act as another admin.
/// Errors come back as { "message": "...", "reason": "SQL_REASON" }.
/// </summary>
[ApiController]
[Route("api/admin")]
[Authorize(Policy = Policies.Admin)]
public sealed class AdminController : ControllerBase
{
    private readonly AdminDb _db;
    private readonly ICurrentUserService _users;
    private readonly IPasswordHasher _passwords;

    public AdminController(AdminDb db, ICurrentUserService users, IPasswordHasher passwords)
    {
        _db = db;
        _users = users;
        _passwords = passwords;
    }

    private int MeId => _users.Get().Id;

    // =================================================================
    // 1) Admins and permissions
    // =================================================================

    /// <summary>GetAllAdministrators</summary>
    [HttpGet("admins")]
    public async Task<IActionResult> ListAdmins() =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_List", new { acting_admin_id = MeId }));

    /// <summary>RegisterAdministrator (super admin only). Body: { adminName, email, password, isSuperAdmin }</summary>
    [HttpPost("admins")]
    public async Task<IActionResult> CreateAdmin([FromBody] CreateAdminRequest request)
    {
        if (string.IsNullOrEmpty(request.Password) || request.Password.Length < 8)
            return BadRequest(new { message = "The password must be at least 8 characters.", reason = "WEAK_PASSWORD" });

        return ToResult(await _db.RowAsync("dbo.usp_Admin_Create", new
        {
            acting_admin_id = MeId,
            admin_name = request.AdminName,
            email = request.Email,
            password_hash = _passwords.Hash(request.Password),
            is_super_admin = request.IsSuperAdmin
        }));
    }

    /// <summary>UpdateAdminProfile (yourself, or anyone if super admin). Body: { adminName, email }</summary>
    [HttpPut("admins/{administratorId:int}")]
    public async Task<IActionResult> UpdateAdmin(int administratorId, [FromBody] UpdateAdminRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_UpdateProfile", new
        {
            acting_admin_id = MeId,
            administrator_id = administratorId,
            admin_name = request.AdminName,
            email = request.Email
        }));

    /// <summary>Turn an admin on/off (super admin only). Body: { isActive }</summary>
    [HttpPut("admins/{administratorId:int}/active")]
    public async Task<IActionResult> SetAdminActive(int administratorId, [FromBody] SetActiveRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_SetActive", new
        {
            acting_admin_id = MeId,
            administrator_id = administratorId,
            is_active = request.IsActive
        }));

    // =================================================================
    // 2) Platform management
    // =================================================================

    /// <summary>GetAllCustomers (search + paging). Each row has totalCount for the pager.</summary>
    [HttpGet("customers")]
    public async Task<IActionResult> ListCustomers(
        [FromQuery] string? search, [FromQuery] bool includeDeleted = false,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 20) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_ListCustomers", new
        {
            acting_admin_id = MeId,
            search,
            include_deleted = includeDeleted,
            page,
            page_size = pageSize
        }));

    /// <summary>GetCustomerBookingHistory</summary>
    [HttpGet("customers/{customerId:int}/bookings")]
    public async Task<IActionResult> GetCustomerBookings(int customerId) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_GetCustomerBookings",
            new { acting_admin_id = MeId, customer_id = customerId }));

    /// <summary>SoftDeleteCustomer. Optional ?reason=</summary>
    [HttpDelete("customers/{customerId:int}")]
    public async Task<IActionResult> SoftDeleteCustomer(int customerId, [FromQuery] string? reason) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_SoftDeleteCustomer",
            new { acting_admin_id = MeId, customer_id = customerId, reason }));

    [HttpPost("customers/{customerId:int}/restore")]
    public async Task<IActionResult> RestoreCustomer(int customerId) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_RestoreCustomer",
            new { acting_admin_id = MeId, customer_id = customerId }));

    /// <summary>UnlockAccount (after too many wrong passwords)</summary>
    [HttpPost("customers/{customerId:int}/unlock")]
    public async Task<IActionResult> UnlockCustomer(int customerId) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_UnlockCustomer",
            new { acting_admin_id = MeId, customer_id = customerId }));

    /// <summary>GetAllProviders. status: Pending / Approved / Rejected / Suspended (or empty for all)</summary>
    [HttpGet("providers")]
    public async Task<IActionResult> ListProviders(
        [FromQuery] string? status, [FromQuery] string? search,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 20) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_ListProviders", new
        {
            acting_admin_id = MeId,
            status = string.IsNullOrWhiteSpace(status) ? null : status,
            search,
            page,
            page_size = pageSize
        }));

    /// <summary>
    /// ApproveProvider (procedure from the store-owner part; the store gets a notification).
    /// Only for a store that is waiting (Pending) or was rejected and applied again.
    /// A suspended store comes back with /reactivate instead.
    /// </summary>
    [HttpPost("providers/{providerId:int}/approve")]
    public async Task<IActionResult> ApproveProvider(int providerId)
    {
        var status = await _db.GetProviderStatusAsync(providerId);
        if (status is null) return ToResult(new DbOutcome(false, "UNKNOWN_PROVIDER", null));
        if (status is not ("Pending" or "Rejected")) return ToResult(new DbOutcome(false, "NOT_PENDING_APPROVE", null));

        return ToResult(await _db.RowAsync("dbo.usp_Admin_ApproveStoreOwner",
            new { administrator_id = MeId, provider_id = providerId }));
    }

    /// <summary>
    /// Reject a NEW store (only while it is Pending). Body: { reason }
    /// A store that is already working is stopped with /suspend instead.
    /// </summary>
    [HttpPost("providers/{providerId:int}/reject")]
    public async Task<IActionResult> RejectProvider(int providerId, [FromBody] ReasonRequest request)
    {
        var status = await _db.GetProviderStatusAsync(providerId);
        if (status is null) return ToResult(new DbOutcome(false, "UNKNOWN_PROVIDER", null));
        if (status != "Pending") return ToResult(new DbOutcome(false, "NOT_PENDING_REJECT", null));

        return ToResult(await _db.RowAsync("dbo.usp_Admin_RejectStoreOwner",
            new { administrator_id = MeId, provider_id = providerId, reason = request.Reason }));
    }

    /// <summary>The notifications this store received (approved / rejected / suspended / reactivated).</summary>
    [HttpGet("providers/{providerId:int}/notifications")]
    public async Task<IActionResult> GetProviderNotifications(int providerId) =>
        Ok(await _db.GetProviderNotificationsAsync(providerId));

    /// <summary>SuspendProvider (its services disappear from search). Body: { reason }</summary>
    [HttpPost("providers/{providerId:int}/suspend")]
    public async Task<IActionResult> SuspendProvider(int providerId, [FromBody] ReasonRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_SuspendProvider",
            new { acting_admin_id = MeId, provider_id = providerId, reason = request.Reason }));

    [HttpPost("providers/{providerId:int}/reactivate")]
    public async Task<IActionResult> ReactivateProvider(int providerId) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_ReactivateProvider",
            new { acting_admin_id = MeId, provider_id = providerId }));

    /// <summary>GetAllBookings. Every filter is optional. from/to are dates like 2026-12-01.</summary>
    [HttpGet("bookings")]
    public async Task<IActionResult> ListBookings(
        [FromQuery] string? status, [FromQuery] int? providerId,
        [FromQuery] DateTime? from, [FromQuery] DateTime? to,
        [FromQuery] int page = 1, [FromQuery] int pageSize = 20) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_ListBookings", new
        {
            acting_admin_id = MeId,
            status = string.IsNullOrWhiteSpace(status) ? null : status,
            provider_id = providerId,
            from_date = from?.Date,
            to_date = to?.Date,
            page,
            page_size = pageSize
        }));

    /// <summary>CustomerContactAdmin: record that a customer contacted me. Body: { customerId }</summary>
    [HttpPost("contacts")]
    public async Task<IActionResult> RecordContact([FromBody] RecordContactRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_RecordCustomerContact",
            new { acting_admin_id = MeId, customer_id = request.CustomerId }));

    /// <summary>GetContactsByAdmin. Without ?administratorId = my contacts.</summary>
    [HttpGet("contacts")]
    public async Task<IActionResult> ListContacts([FromQuery] int? administratorId) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_ListContacts",
            new { acting_admin_id = MeId, administrator_id = administratorId }));

    // =================================================================
    // 3) Commission
    // =================================================================

    /// <summary>GetCommissionRate</summary>
    [HttpGet("commission/rate")]
    public async Task<IActionResult> GetCommissionRate() =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_GetCommissionRate", new { acting_admin_id = MeId }));

    /// <summary>UpdateCommissionRate (super admin, 0 to 100, new bookings only). Body: { ratePercent, note }</summary>
    [HttpPut("commission/rate")]
    public async Task<IActionResult> SetCommissionRate([FromBody] SetCommissionRateRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_SetCommissionRate",
            new { acting_admin_id = MeId, rate_percent = request.RatePercent, note = request.Note }));

    [HttpGet("commission/history")]
    public async Task<IActionResult> GetCommissionHistory() =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_GetCommissionHistory", new { acting_admin_id = MeId }));

    /// <summary>CalculateCommission + CalculateProviderEarnings for one booking</summary>
    [HttpGet("commission/bookings/{bookingId:int}")]
    public async Task<IActionResult> GetBookingCommission(int bookingId) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_GetBookingCommission",
            new { acting_admin_id = MeId, booking_id = bookingId }));

    /// <summary>GetTotalCommissionByPeriod. Default: last 30 days. Answer: { totals, byProvider }</summary>
    [HttpGet("commission/report")]
    public async Task<IActionResult> GetCommissionReport([FromQuery] DateTime? from, [FromQuery] DateTime? to) =>
        ToResult(await _db.SetsAsync("dbo.usp_Admin_CommissionReport",
            new { acting_admin_id = MeId, from_date = from?.Date, to_date = to?.Date },
            new ResultSet("totals", SingleRow: true),
            new ResultSet("byProvider")));

    /// <summary>GetProviderEarningsReport. Answer: { summary, bookings }</summary>
    [HttpGet("commission/providers/{providerId:int}")]
    public async Task<IActionResult> GetProviderEarnings(int providerId, [FromQuery] DateTime? from, [FromQuery] DateTime? to) =>
        ToResult(await _db.SetsAsync("dbo.usp_Admin_ProviderEarningsReport",
            new { acting_admin_id = MeId, provider_id = providerId, from_date = from?.Date, to_date = to?.Date },
            new ResultSet("summary", SingleRow: true),
            new ResultSet("bookings")));

    // =================================================================
    // 4) Complaints
    // =================================================================

    /// <summary>GetAllComplaints. status: Open / In Review / Resolved (or empty for all)</summary>
    [HttpGet("complaints")]
    public async Task<IActionResult> ListComplaints(
        [FromQuery] string? status, [FromQuery] int page = 1, [FromQuery] int pageSize = 20) =>
        ToResult(await _db.ListAsync("dbo.usp_Admin_ListComplaints", new
        {
            acting_admin_id = MeId,
            status = string.IsNullOrWhiteSpace(status) ? null : status,
            page,
            page_size = pageSize
        }));

    /// <summary>GetComplaintDetails (with the booking, customer and store)</summary>
    [HttpGet("complaints/{complaintId:int}")]
    public async Task<IActionResult> GetComplaint(int complaintId) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_GetComplaint",
            new { acting_admin_id = MeId, complaint_id = complaintId }));

    /// <summary>UpdateComplaintStatus. Body: { status: "Open" | "In Review" }</summary>
    [HttpPut("complaints/{complaintId:int}/status")]
    public async Task<IActionResult> UpdateComplaintStatus(int complaintId, [FromBody] ComplaintStatusRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_UpdateComplaintStatus",
            new { acting_admin_id = MeId, complaint_id = complaintId, status = request.Status }));

    /// <summary>ResolveComplaint + NotifyCustomerOnResolution (trigger). Body: { resolutionNote }</summary>
    [HttpPost("complaints/{complaintId:int}/resolve")]
    public async Task<IActionResult> ResolveComplaint(int complaintId, [FromBody] ResolveComplaintRequest request) =>
        ToResult(await _db.RowAsync("dbo.usp_Admin_ResolveComplaint",
            new { acting_admin_id = MeId, complaint_id = complaintId, resolution_note = request.ResolutionNote }));

    // =================================================================
    // 5) Dashboard
    // =================================================================

    /// <summary>
    /// Dashboard for a period (default last 30 days).
    /// Answer: { summary, bookingsByStatus, topServices, topProviders }
    /// </summary>
    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboard([FromQuery] DateTime? from, [FromQuery] DateTime? to, [FromQuery] int top = 5) =>
        ToResult(await _db.SetsAsync("dbo.usp_Admin_GetDashboard",
            new { acting_admin_id = MeId, from_date = from?.Date, to_date = to?.Date, top },
            new ResultSet("summary", SingleRow: true),
            new ResultSet("bookingsByStatus"),
            new ResultSet("topServices"),
            new ResultSet("topProviders")));

    /// <summary>All-time numbers in one object (total bookings, revenue, open complaints, ...)</summary>
    [HttpGet("dashboard/summary")]
    public async Task<IActionResult> GetDashboardSummary() =>
        Ok((await _db.ViewAsync(AdminView.vw_Admin_DashboardSummary)).FirstOrDefault());

    /// <summary>GetBookingsByStatus</summary>
    [HttpGet("dashboard/bookings-by-status")]
    public async Task<IActionResult> GetBookingsByStatus() =>
        Ok(await _db.ViewAsync(AdminView.vw_Admin_BookingsByStatus));

    /// <summary>GetTopServices: every service with its bookings count (sort by bookingsCount)</summary>
    [HttpGet("dashboard/services")]
    public async Task<IActionResult> GetServiceStats() =>
        Ok(await _db.ViewAsync(AdminView.vw_Admin_ServiceStats));

    /// <summary>GetTopProviders: every store with rating and money (sort by averageRating)</summary>
    [HttpGet("dashboard/providers")]
    public async Task<IActionResult> GetProviderStats() =>
        Ok(await _db.ViewAsync(AdminView.vw_Admin_ProviderStats));

    /// <summary>GetRevenueSummary per month</summary>
    [HttpGet("dashboard/monthly-revenue")]
    public async Task<IActionResult> GetMonthlyRevenue() =>
        Ok(await _db.ViewAsync(AdminView.vw_Admin_MonthlyRevenue));

    /// <summary>GetNewCustomersCount per month</summary>
    [HttpGet("dashboard/new-customers")]
    public async Task<IActionResult> GetNewCustomers() =>
        Ok(await _db.ViewAsync(AdminView.vw_Admin_NewCustomersByMonth));

    // =================================================================

    private IActionResult ToResult(DbOutcome outcome)
    {
        if (outcome.Ok) return Ok(outcome.Data);

        var reason = outcome.Reason ?? "FAILED";
        var (status, message) = Describe(reason);
        return StatusCode(status, new { message, reason });
    }

    /// <summary>The "reason" values of the admin procedures (DATABASE.sql) -> HTTP status + readable message.</summary>
    private static (int Status, string Message) Describe(string reason) => reason switch
    {
        "NOT_ALLOWED" => (403, "You are not allowed to do this (your admin account may be turned off)."),
        "NOT_SUPER_ADMIN" => (403, "Only a super admin can do this."),
        "UNKNOWN_ADMIN" => (404, "Admin not found."),
        "UNKNOWN_CUSTOMER" => (404, "Customer not found."),
        "UNKNOWN_PROVIDER" => (404, "Store not found."),
        "UNKNOWN_COMPLAINT" => (404, "Complaint not found."),
        "NOT_FOUND" => (404, "Not found."),
        "EMAIL_TAKEN" => (409, "This email is already used."),
        "ALREADY_DELETED" => (409, "This customer is already deleted."),
        "NOT_DELETED" => (409, "This customer is not deleted."),
        "ALREADY_RESOLVED" => (409, "This complaint is already resolved."),
        "HAS_ACTIVE_BOOKINGS" => (409, "This customer still has active bookings."),
        "INVALID_STATE" => (409, "This cannot be done in the current status."),
        "NOT_PENDING_REJECT" => (409, "Only a store that is waiting for approval can be rejected. To stop a working store, suspend it."),
        "NOT_PENDING_APPROVE" => (409, "This store is already approved or suspended. To bring back a suspended store, reactivate it."),
        "CANNOT_CHANGE_SELF" => (409, "You cannot turn off your own account."),
        "NAME_REQUIRED" => (400, "Name is required."),
        "PASSWORD_REQUIRED" => (400, "Password is required."),
        "REASON_REQUIRED" => (400, "A reason is required."),
        "NOTE_REQUIRED" => (400, "A resolution note is required."),
        "INVALID_RATE" => (400, "The rate must be between 0 and 100."),
        "INVALID_RANGE" => (400, "The start date must be before the end date."),
        "INVALID_STATUS" => (400, "Status must be 'Open' or 'In Review'."),
        _ => (400, reason)
    };
}
