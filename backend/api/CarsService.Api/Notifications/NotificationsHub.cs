using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace CarsService.Api.Notifications;

/// <summary>
/// Live notifications: /hubs/notifications
/// The page connects once (token as ?access_token=, or ?as=provider / ?as=admin for the test users)
/// and listens to "NotificationReceived". Each user is put in their own group, so they only get theirs.
/// </summary>
[Authorize] // customers, store owners and admins
public sealed class NotificationsHub : Hub
{
    public const string ReceivedEvent = "NotificationReceived";

    public static string GroupFor(string userType, int userId) => $"notify:{userType}:{userId}";

    public override async Task OnConnectedAsync()
    {
        var me = CurrentUserService.From(Context.User);
        await Groups.AddToGroupAsync(Context.ConnectionId, GroupFor(me.SqlUserType, me.Id));
        await base.OnConnectedAsync();
    }
}
