using System.Data;
using CarsService.Api.Data;
using Dapper;
using Microsoft.AspNetCore.SignalR;

namespace CarsService.Api.Notifications;

/// <summary>
/// The notifications are written by the database (triggers), so the API does not know when
/// one is added. This worker looks at the Notification table every 2 seconds and sends the
/// new ones (and chat notifications that got a newer message) to their owner on
/// /hubs/notifications. So the bell updates by itself, from any source (app or SSMS).
/// </summary>
public sealed class NotificationPushWorker : BackgroundService
{
    private static readonly TimeSpan Every = TimeSpan.FromSeconds(2);

    private readonly IDbConnectionFactory _db;
    private readonly IHubContext<NotificationsHub> _hub;
    private readonly ILogger<NotificationPushWorker> _log;

    private int _lastId;
    private DateTime _lastDate;
    private HashSet<(int, DateTime)> _sentAtLastDate = new();

    public NotificationPushWorker(IDbConnectionFactory db, IHubContext<NotificationsHub> hub, ILogger<NotificationPushWorker> log)
    {
        _db = db;
        _hub = hub;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // start from "now": old notifications are not pushed again
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var conn = _db.Create();
                var start = await conn.QuerySingleAsync<(int? LastId, DateTime? LastDate)>(
                    "SELECT MAX(notification_id), MAX(notification_date) FROM dbo.Notification");
                _lastId = start.LastId ?? 0;
                _lastDate = start.LastDate ?? DateTime.Now;
                break;
            }
            catch (Exception ex)
            {
                _log.LogWarning("Notifications: database not ready yet ({Message}). Trying again.", ex.Message);
                await Task.Delay(TimeSpan.FromSeconds(10), stoppingToken);
            }
        }

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await PushNewAsync(stoppingToken);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                _log.LogWarning("Notifications: could not check for new ones ({Message}).", ex.Message);
            }

            await Task.Delay(Every, stoppingToken);
        }
    }

    private async Task PushNewAsync(CancellationToken ct)
    {
        using var conn = _db.Create();
        var rows = (await conn.QueryAsync<PushRow>(
            @"SELECT TOP (200)
                     n.notification_id, n.notification_message AS message,
                     ISNULL(n.notification_status, 'Unread') AS status,
                     CAST(CASE WHEN n.notification_status = 'Read' THEN 1 ELSE 0 END AS BIT) AS is_read,
                     n.notification_date AS sent_at, n.notification_type AS type, n.related_id,
                     n.recipient_type,
                     CASE n.recipient_type WHEN 'Customer' THEN n.customer_id
                                           WHEN 'Provider' THEN n.provider_id
                                           ELSE n.recipient_id END AS recipient_key
              FROM dbo.Notification AS n
              WHERE n.notification_id > @lastId OR n.notification_date >= @lastDate
              ORDER BY n.notification_date, n.notification_id",
            new { lastId = _lastId, lastDate = _lastDate })).ToList();

        foreach (var row in rows)
        {
            // already sent in an earlier round (same id and same time)
            if (row.SentAt == _lastDate && _sentAtLastDate.Contains((row.NotificationId, row.SentAt))) continue;
            if (row.NotificationId <= _lastId && row.SentAt < _lastDate) continue;
            if (row.IsRead || row.RecipientKey is null) continue;

            var item = new NotificationItem
            {
                NotificationId = row.NotificationId,
                Message = row.Message,
                Status = row.Status,
                IsRead = row.IsRead,
                SentAt = row.SentAt,
                Type = row.Type,
                RelatedId = row.RelatedId
            };

            await _hub.Clients.Group(NotificationsHub.GroupFor(row.RecipientType, row.RecipientKey.Value))
                .SendAsync(NotificationsHub.ReceivedEvent, item, ct);
        }

        if (rows.Count == 0) return;

        _lastId = Math.Max(_lastId, rows.Max(r => r.NotificationId));
        var newest = rows.Max(r => r.SentAt);
        if (newest > _lastDate)
        {
            _lastDate = newest;
            _sentAtLastDate = new();
        }
        foreach (var r in rows.Where(r => r.SentAt == _lastDate))
            _sentAtLastDate.Add((r.NotificationId, r.SentAt));
    }

    private sealed class PushRow
    {
        public int NotificationId { get; set; }
        public string? Message { get; set; }
        public string Status { get; set; } = "Unread";
        public bool IsRead { get; set; }
        public DateTime SentAt { get; set; }
        public string? Type { get; set; }
        public int? RelatedId { get; set; }
        public string RecipientType { get; set; } = "";
        public int? RecipientKey { get; set; }
    }
}
