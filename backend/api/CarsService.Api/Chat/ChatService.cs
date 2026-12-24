using CarsService.Api.Ai;
using CarsService.Api.Auth;
using Microsoft.AspNetCore.SignalR;

namespace CarsService.Api.Chat;

/// <summary>
/// The chat rules: who can do what, sending live events, and the AI parts.
/// The controller calls this; this calls ChatRepository (SQL) and ReplyAssistant (AI).
/// </summary>
public sealed class ChatService
{
    public const int MaxMessageLength = 2000;

    private readonly ChatRepository _repo;
    private readonly ICurrentUserService _users;
    private readonly IHubContext<ChatHub> _hub;
    private readonly AutoReplyQueue _autoReplies;
    private readonly ReplyAssistant _assistant;
    private readonly ILogger<ChatService> _log;

    public ChatService(
        ChatRepository repo,
        ICurrentUserService users,
        IHubContext<ChatHub> hub,
        AutoReplyQueue autoReplies,
        ReplyAssistant assistant,
        ILogger<ChatService> log)
    {
        _repo = repo;
        _users = users;
        _hub = hub;
        _autoReplies = autoReplies;
        _assistant = assistant;
        _log = log;
    }

    private CurrentUser Me => _users.Get();

    // ------------------------------------------------------------------
    // Conversations
    // ------------------------------------------------------------------

    public CurrentUserInfo GetCurrentUser() => new(Me.SqlUserType, Me.Id);

    public async Task<ServiceResult<IReadOnlyList<ConversationSummary>>> ListConversationsAsync() =>
        ServiceResult<IReadOnlyList<ConversationSummary>>.Success(await _repo.ListConversationsAsync(Me));

    public async Task<ServiceResult<ConversationDetails>> OpenConversationAsync(OpenConversationRequest request)
    {
        var me = Me;
        int customerId, providerId;

        if (me.Role == UserRole.Customer)
        {
            if (request.ProviderId is not int pid)
                return ServiceResult<ConversationDetails>.Fail(400, "Send providerId to open a chat with a store.");
            customerId = me.Id;
            providerId = pid;
        }
        else
        {
            if (request.CustomerId is not int cid)
                return ServiceResult<ConversationDetails>.Fail(400, "Send customerId to open a chat with a customer.");
            customerId = cid;
            providerId = me.Id;

            // A store owner cannot start a new chat: only the customer can.
            // The store can still open a chat that the customer already started.
            var mine = await _repo.ListConversationsAsync(me);
            if (!mine.Any(c => c.CustomerId == cid))
                return ServiceResult<ConversationDetails>.Fail(403,
                    "Only the customer can start a chat. You can reply to chats that customers started.");
        }

        var result = await _repo.OpenConversationAsync(customerId, providerId);
        if (!result.Success || result.ConversationId is not int conversationId)
            return FailFromReason<ConversationDetails>(result.Reason);

        return await GetConversationAsync(conversationId);
    }

    public async Task<ServiceResult<ConversationDetails>> GetConversationAsync(int conversationId)
    {
        var details = await _repo.GetConversationAsync(conversationId, Me);
        return details is null
            ? ServiceResult<ConversationDetails>.Fail(404, "Conversation not found.")
            : ServiceResult<ConversationDetails>.Success(details);
    }

    // ------------------------------------------------------------------
    // Messages
    // ------------------------------------------------------------------

    public async Task<ServiceResult<IReadOnlyList<ChatMessage>>> GetMessagesAsync(
        int conversationId, int? beforeMessageId, int limit)
    {
        var me = Me;
        if (await _repo.GetConversationAsync(conversationId, me) is null)
            return ServiceResult<IReadOnlyList<ChatMessage>>.Fail(404, "Conversation not found.");

        var messages = await _repo.GetMessagesAsync(conversationId, me, beforeMessageId, Math.Clamp(limit, 1, 200));
        return ServiceResult<IReadOnlyList<ChatMessage>>.Success(messages);
    }

    public async Task<ServiceResult<ChatMessage>> SendMessageAsync(int conversationId, SendMessageRequest request)
    {
        var me = Me;
        var text = request.Text?.Trim() ?? "";

        if (text.Length == 0)
            return ServiceResult<ChatMessage>.Fail(400, "The message is empty.");
        if (text.Length > MaxMessageLength)
            return ServiceResult<ChatMessage>.Fail(400, $"The message is longer than {MaxMessageLength} characters.");

        var conversation = await _repo.GetConversationAsync(conversationId, me);
        if (conversation is null)
            return ServiceResult<ChatMessage>.Fail(404, "Conversation not found.");

        var fromSuggestion = me.Role == UserRole.Provider && request.FromSuggestion;
        var result = await _repo.SendMessageAsync(
            conversationId, me.SqlUserType, me.Id, text, request.BookingId, fromSuggestion);

        if (!result.Success)
            return FailFromReason<ChatMessage>(result.Reason);

        var message = result.ToMessage();
        await BroadcastMessageAsync(message, conversation.CustomerId, conversation.ProviderId);

        // Customer wrote while the store's "AI replies for me" is on: answer in the background
        if (me.Role == UserRole.Customer && conversation.AutoReplyEnabled)
            _autoReplies.Enqueue(conversationId);

        return ServiceResult<ChatMessage>.Success(message);
    }

    public async Task<ServiceResult<MarkReadResult>> MarkAsReadAsync(int conversationId)
    {
        var me = Me;
        var result = await _repo.MarkAsReadAsync(conversationId, me);
        if (!result.Success)
            return FailFromReason<MarkReadResult>(result.Reason);

        if (result.MarkedCount > 0)
            await _hub.Clients.Group(ChatGroups.Conversation(conversationId))
                .SendAsync(ChatEvents.MessagesRead, conversationId, me.SqlUserType);

        return ServiceResult<MarkReadResult>.Success(result);
    }

    // ------------------------------------------------------------------
    // AI: reply suggestions (store owner only)
    // ------------------------------------------------------------------

    public async Task<ServiceResult<ReplySuggestions>> GetReplySuggestionsAsync(
        int conversationId, CancellationToken ct)
    {
        var me = Me;
        if (me.Role != UserRole.Provider)
            return ServiceResult<ReplySuggestions>.Fail(403, "Only the store owner gets reply suggestions.");

        if (await _repo.GetConversationAsync(conversationId, me) is null)
            return ServiceResult<ReplySuggestions>.Fail(404, "Conversation not found.");

        var context = await _repo.GetAiContextAsync(conversationId);
        if (context is null)
            return ServiceResult<ReplySuggestions>.Fail(404, "Conversation not found.");

        try
        {
            var suggestions = await _assistant.SuggestRepliesAsync(context, ct);
            return ServiceResult<ReplySuggestions>.Success(new ReplySuggestions(suggestions));
        }
        catch (AiException ex)
        {
            _log.LogWarning("Reply suggestions failed: {Message}", ex.Message);
            return ServiceResult<ReplySuggestions>.Fail(503, ex.Message);
        }
    }

    // ------------------------------------------------------------------
    // AI: automatic replies (store owner's switch)
    // ------------------------------------------------------------------

    public async Task<ServiceResult<AutoReplySetting>> GetAutoReplyAsync()
    {
        var me = Me;
        if (me.Role != UserRole.Provider)
            return ServiceResult<AutoReplySetting>.Fail(403, "Only the store owner has this setting.");

        return ServiceResult<AutoReplySetting>.Success(await _repo.GetAutoReplyAsync(me.Id));
    }

    public async Task<ServiceResult<AutoReplySetting>> SetAutoReplyAsync(bool enabled)
    {
        var me = Me;
        if (me.Role != UserRole.Provider)
            return ServiceResult<AutoReplySetting>.Fail(403, "Only the store owner has this setting.");

        var result = await _repo.SetAutoReplyAsync(me.Id, enabled);
        if (!result.Success)
            return FailFromReason<AutoReplySetting>(result.Reason);

        return ServiceResult<AutoReplySetting>.Success(await _repo.GetAutoReplyAsync(me.Id));
    }

    /// <summary>
    /// Called by AutoReplyWorker in the background (no logged-in user here).
    /// Answers only if the switch is still on and the last message is from the customer.
    /// </summary>
    public async Task RunAutoReplyAsync(int conversationId, CancellationToken ct)
    {
        var context = await _repo.GetAiContextAsync(conversationId);
        if (context is null) return;

        var providerId = context.Info.ProviderId;
        var customerId = context.Info.CustomerId;

        var setting = await _repo.GetAutoReplyAsync(providerId);
        if (!setting.AutoReplyEnabled) return;

        var last = context.Messages.LastOrDefault();
        if (last is null || last.SenderType != "Customer") return;

        var group = _hub.Clients.Group(ChatGroups.Conversation(conversationId));
        await group.SendAsync(ChatEvents.AiTyping, conversationId, true, ct);

        try
        {
            var reply = await _assistant.WriteAutoReplyAsync(context, ct);

            var result = await _repo.SendMessageAsync(conversationId, "AI", providerId, reply, null, true);
            if (result.Success)
                await BroadcastMessageAsync(result.ToMessage(), customerId, providerId);
            else
                _log.LogWarning("Auto reply was not saved: {Reason}", result.Reason);
        }
        catch (AiException ex)
        {
            _log.LogWarning("Auto reply failed for conversation {Id}: {Message}", conversationId, ex.Message);
        }
        finally
        {
            await group.SendAsync(ChatEvents.AiTyping, conversationId, false, CancellationToken.None);
        }
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    private async Task BroadcastMessageAsync(ChatMessage message, int customerId, int providerId)
    {
        await _hub.Clients.Group(ChatGroups.Conversation(message.ConversationId))
            .SendAsync(ChatEvents.MessageReceived, message);

        await _hub.Clients.Groups(new[] { ChatGroups.Customer(customerId), ChatGroups.Provider(providerId) })
            .SendAsync(ChatEvents.ConversationUpdated, message.ConversationId);
    }

    private static ServiceResult<T> FailFromReason<T>(string reason) => reason switch
    {
        "NOT_ALLOWED" => ServiceResult<T>.Fail(403, "You are not part of this conversation."),
        "UNKNOWN_CUSTOMER" => ServiceResult<T>.Fail(404, "Customer not found."),
        "UNKNOWN_PROVIDER" => ServiceResult<T>.Fail(404, "Store not found or not approved yet."),
        "UNKNOWN_BOOKING" => ServiceResult<T>.Fail(400, "This booking is not between this customer and this store."),
        "EMPTY_MESSAGE" => ServiceResult<T>.Fail(400, "The message is empty."),
        _ => ServiceResult<T>.Fail(400, reason)
    };
}
