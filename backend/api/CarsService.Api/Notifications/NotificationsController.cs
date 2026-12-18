using System.Data;
using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Notifications;

/// <summary>One notification in the bell list.</summary>
public sealed class NotificationItem
{
    public int NotificationId { get; set; }
    public string? Message { get; set; }
    public string Status { get; set; } = "Unread";
    public bool IsRead { get; set; }
    public DateTime SentAt { get; set; }

    /// <summary>StoreStatus / Complaint / Booking / NewStore / NewComplaint / ChatMessage (null for old rows)</summary>
    public string? Type { get; set; }

    /// <summary>The id the notification is about (booking, complaint, store or conversation), to open the right page.</summary>
    public int? RelatedId { get; set; }

    // only used to fill "total" in the list answer
    internal int TotalCount { get; set; }
}

/// <summary>
/// The notifications bell for customers, store owners and admins.
/// Who is asking comes from the login token, so each user only sees their own.
/// New notifications also arrive live on the SignalR hub /hubs/notifications ("NotificationReceived").
/// The notifications themselves are written by the database (triggers): store approved /
/// rejected / suspended / reactivated, complaint resolved, and so on.
/// </summary>
[ApiController]
[Route("api/notifications")]
[Authorize] // any signed-in user: customer, store owner or admin
public sealed class NotificationsController : ControllerBase
{
    private readonly IDbConnectionFactory _db;
    private readonly ICurrentUserService _users;

    public NotificationsController(IDbConnectionFactory db, ICurrentUserService users)
    {
        _db = db;
        _users = users;
    }

    /// <summary>
    /// GetMyNotifications, newest first.
    /// GET /api/notifications?unreadOnly=false&amp;page=1&amp;pageSize=20
    /// Answer: { total, items: [ { notificationId, message, status, isRead, sentAt, type, relatedId } ] }
    /// </summary>
    [HttpGet]
    public async Task<IActionResult> GetMine(
        [FromQuery] bool unreadOnly = false, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var me = _users.Get();
        using var conn = _db.Create();
        var items = (await conn.QueryAsync<NotificationItem>("dbo.usp_Notification_List",
            new { user_type = me.SqlUserType, user_id = me.Id, unread_only = unreadOnly, page, page_size = pageSize },
            commandType: CommandType.StoredProcedure)).ToList();

        return Ok(new { total = items.Count > 0 ? items[0].TotalCount : 0, items });
    }

    /// <summary>The red number on the bell. Answer: { unreadCount }</summary>
    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var me = _users.Get();
        using var conn = _db.Create();
        var count = await conn.ExecuteScalarAsync<int>("dbo.usp_Notification_UnreadCount",
            new { user_type = me.SqlUserType, user_id = me.Id },
            commandType: CommandType.StoredProcedure);

        return Ok(new { unreadCount = count });
    }

    /// <summary>Mark one notification as read. 404 if it is not yours.</summary>
    [HttpPut("{notificationId:int}/read")]
    public Task<IActionResult> MarkRead(int notificationId) => Mark(notificationId);

    /// <summary>Mark all my notifications as read. Answer: { marked }</summary>
    [HttpPut("read-all")]
    public Task<IActionResult> MarkAllRead() => Mark(null);

    private async Task<IActionResult> Mark(int? notificationId)
    {
        var me = _users.Get();
        using var conn = _db.Create();
        var row = await conn.QuerySingleAsync<MarkResult>("dbo.usp_Notification_MarkRead",
            new { user_type = me.SqlUserType, user_id = me.Id, notification_id = notificationId },
            commandType: CommandType.StoredProcedure);

        return row.Success
            ? Ok(new { marked = row.Marked })
            : NotFound(new { message = "Notification not found.", reason = row.Reason });
    }

    private sealed class MarkResult
    {
        public bool Success { get; set; }
        public string? Reason { get; set; }
        public int Marked { get; set; }
    }
}
