using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace CarsService.Api.Chat;

/// <summary>Names of the live events the front end listens to.</summary>
public static class ChatEvents
{
    /// <summary>(ChatMessage message) a new message in an open conversation.</summary>
    public const string MessageReceived = "MessageReceived";

    /// <summary>(int conversationId) something changed in one of my conversations: refresh the list.</summary>
    public const string ConversationUpdated = "ConversationUpdated";

    /// <summary>(int conversationId, string readerType) the other side read the messages.</summary>
    public const string MessagesRead = "MessagesRead";

    /// <summary>(int conversationId, bool isTyping) the AI is writing an automatic reply.</summary>
    public const string AiTyping = "AiTyping";
}

public static class ChatGroups
{
    public static string Conversation(int conversationId) => $"conversation-{conversationId}";
    public static string Customer(int customerId) => $"customer-{customerId}";
    public static string Provider(int providerId) => $"provider-{providerId}";

    public static string ForUser(CurrentUser user) =>
        user.Role == UserRole.Provider ? Provider(user.Id) : Customer(user.Id);
}

/// <summary>
/// Live connection for the chat (SignalR). URL: /hubs/chat
/// The front end connects once, then calls JoinConversation for the open chat.
/// Only signed-in customers and store owners can connect (token as ?access_token=).
/// </summary>
[Authorize(Policy = Policies.CustomerOrProvider)]
public sealed class ChatHub : Hub
{
    private readonly ChatRepository _repo;

    public ChatHub(ChatRepository repo) => _repo = repo;

    private CurrentUser Me => CurrentUserService.From(Context.User);

    public override async Task OnConnectedAsync()
    {
        // Every user listens to their own group, to hear about all their conversations
        await Groups.AddToGroupAsync(Context.ConnectionId, ChatGroups.ForUser(Me));
        await base.OnConnectedAsync();
    }

    public async Task JoinConversation(int conversationId)
    {
        if (await _repo.GetConversationAsync(conversationId, Me) is null)
            throw new HubException("You are not part of this conversation.");

        await Groups.AddToGroupAsync(Context.ConnectionId, ChatGroups.Conversation(conversationId));
    }

    public Task LeaveConversation(int conversationId) =>
        Groups.RemoveFromGroupAsync(Context.ConnectionId, ChatGroups.Conversation(conversationId));
}
