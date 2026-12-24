using System.Data;
using CarsService.Api.Auth;
using CarsService.Api.Data;
using Dapper;

namespace CarsService.Api.Chat;

/// <summary>
/// Calls the chat procedures in DATABASE.sql (Part 4). One method per procedure.
/// </summary>
public sealed class ChatRepository
{
    private readonly IDbConnectionFactory _db;

    public ChatRepository(IDbConnectionFactory db) => _db = db;

    public async Task<OpenConversationResult> OpenConversationAsync(int customerId, int providerId)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleAsync<OpenConversationResult>(
            "dbo.usp_Chat_OpenConversation",
            new { customer_id = customerId, provider_id = providerId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ConversationSummary>> ListConversationsAsync(CurrentUser user)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<ConversationSummary>(
            "dbo.usp_Chat_ListConversations",
            new { user_type = user.SqlUserType, user_id = user.Id },
            commandType: CommandType.StoredProcedure);
        return rows.AsList();
    }

    /// <summary>Null when the conversation does not exist or the user is not part of it.</summary>
    public async Task<ConversationDetails?> GetConversationAsync(int conversationId, CurrentUser user)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<ConversationDetails>(
            "dbo.usp_Chat_GetConversation",
            new { conversation_id = conversationId, user_type = user.SqlUserType, user_id = user.Id },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ChatMessage>> GetMessagesAsync(
        int conversationId, CurrentUser user, int? beforeMessageId, int limit)
    {
        using var conn = _db.Create();
        var rows = await conn.QueryAsync<ChatMessage>(
            "dbo.usp_Chat_GetMessages",
            new
            {
                conversation_id = conversationId,
                user_type = user.SqlUserType,
                user_id = user.Id,
                before_message_id = beforeMessageId,
                limit
            },
            commandType: CommandType.StoredProcedure);
        return rows.AsList();
    }

    /// <param name="senderType">Customer, Provider or AI</param>
    /// <param name="senderId">The customer id, or the store id for Provider and AI</param>
    public async Task<SendMessageResult> SendMessageAsync(
        int conversationId, string senderType, int senderId, string text, int? bookingId, bool isAiGenerated)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleAsync<SendMessageResult>(
            "dbo.usp_Chat_SendMessage",
            new
            {
                conversation_id = conversationId,
                sender_type = senderType,
                sender_id = senderId,
                message_text = text,
                booking_id = bookingId,
                is_ai_generated = isAiGenerated
            },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<MarkReadResult> MarkAsReadAsync(int conversationId, CurrentUser user)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleAsync<MarkReadResult>(
            "dbo.usp_Chat_MarkAsRead",
            new { conversation_id = conversationId, user_type = user.SqlUserType, user_id = user.Id },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<AutoReplySetting> GetAutoReplyAsync(int providerId)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleAsync<AutoReplySetting>(
            "dbo.usp_Chat_GetAutoReply",
            new { provider_id = providerId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<ProcResult> SetAutoReplyAsync(int providerId, bool enabled)
    {
        using var conn = _db.Create();
        return await conn.QuerySingleAsync<ProcResult>(
            "dbo.usp_Chat_SetAutoReply",
            new { provider_id = providerId, enabled },
            commandType: CommandType.StoredProcedure);
    }

    /// <summary>Null when the conversation does not exist.</summary>
    public async Task<AiContext?> GetAiContextAsync(int conversationId, int messageCount = 12)
    {
        using var conn = _db.Create();
        using var grid = await conn.QueryMultipleAsync(
            "dbo.usp_Chat_GetAiContext",
            new { conversation_id = conversationId, message_count = messageCount },
            commandType: CommandType.StoredProcedure);

        // The procedure returns nothing when the conversation does not exist
        if (grid.IsConsumed) return null;

        var info = await grid.ReadSingleOrDefaultAsync<AiStoreAndCustomer>();
        if (info is null) return null;

        return new AiContext
        {
            Info = info,
            Services = (await grid.ReadAsync<AiService>()).AsList(),
            FreeSlots = (await grid.ReadAsync<AiSlot>()).AsList(),
            Centers = (await grid.ReadAsync<AiCenter>()).AsList(),
            Vehicles = (await grid.ReadAsync<AiVehicle>()).AsList(),
            Bookings = (await grid.ReadAsync<AiBooking>()).AsList(),
            Messages = (await grid.ReadAsync<AiMessage>()).AsList()
        };
    }
}
