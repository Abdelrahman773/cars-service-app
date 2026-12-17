namespace CarsService.Api.Chat;

// ---------------------------------------------------------------
// What the API returns (sent to the front end as camelCase JSON)
// ---------------------------------------------------------------

public sealed class ConversationSummary
{
    public int ConversationId { get; set; }
    public int CustomerId { get; set; }
    public string CustomerName { get; set; } = "";
    public int ProviderId { get; set; }
    public string ProviderName { get; set; } = "";
    public DateTime CreatedAt { get; set; }
    public DateTime? LastMessageAt { get; set; }
    public string? LastMessageText { get; set; }
    public string? LastMessageSender { get; set; }
    public int UnreadCount { get; set; }
}

public sealed class ConversationDetails
{
    public int ConversationId { get; set; }
    public int CustomerId { get; set; }
    public string CustomerName { get; set; } = "";
    public int ProviderId { get; set; }
    public string ProviderName { get; set; } = "";
    public DateTime CreatedAt { get; set; }
    public DateTime? LastMessageAt { get; set; }
    public bool AutoReplyEnabled { get; set; }
}

public class ChatMessage
{
    public int MessageId { get; set; }
    public int ConversationId { get; set; }
    /// <summary>Customer, Provider or AI (automatic reply for the store).</summary>
    public string SenderType { get; set; } = "";
    public int SenderId { get; set; }
    public string MessageText { get; set; } = "";
    public int? BookingId { get; set; }
    public bool IsAiGenerated { get; set; }
    public bool IsRead { get; set; }
    public DateTime SentAt { get; set; }
}

public sealed record CurrentUserInfo(string Role, int Id);

public sealed record ReplySuggestions(IReadOnlyList<string> Suggestions);

public sealed class AutoReplySetting
{
    public int ProviderId { get; set; }
    public bool AutoReplyEnabled { get; set; }
}

// ---------------------------------------------------------------
// What the front end sends
// ---------------------------------------------------------------

/// <summary>A customer sends ProviderId, a store owner sends CustomerId.</summary>
public sealed record OpenConversationRequest(int? ProviderId, int? CustomerId);

/// <summary>FromSuggestion = true when the store owner sent one of the AI suggestions.</summary>
public sealed record SendMessageRequest(string Text, int? BookingId, bool FromSuggestion = false);

public sealed record SetAutoReplyRequest(bool Enabled);

// ---------------------------------------------------------------
// Rows returned by the SQL procedures
// ---------------------------------------------------------------

public class ProcResult
{
    public bool Success { get; set; }
    public string Reason { get; set; } = "";
}

public sealed class OpenConversationResult : ProcResult
{
    public int? ConversationId { get; set; }
}

public sealed class SendMessageResult : ProcResult
{
    public int? MessageId { get; set; }
    public int ConversationId { get; set; }
    public string? SenderType { get; set; }
    public int SenderId { get; set; }
    public string? MessageText { get; set; }
    public int? BookingId { get; set; }
    public bool IsAiGenerated { get; set; }
    public bool IsRead { get; set; }
    public DateTime SentAt { get; set; }

    public ChatMessage ToMessage() => new()
    {
        MessageId = MessageId ?? 0,
        ConversationId = ConversationId,
        SenderType = SenderType ?? "",
        SenderId = SenderId,
        MessageText = MessageText ?? "",
        BookingId = BookingId,
        IsAiGenerated = IsAiGenerated,
        IsRead = IsRead,
        SentAt = SentAt
    };
}

public sealed class MarkReadResult : ProcResult
{
    public int MarkedCount { get; set; }
}

// ---------------------------------------------------------------
// Data the AI reads (usp_Chat_GetAiContext)
// ---------------------------------------------------------------

public sealed class AiContext
{
    public AiStoreAndCustomer Info { get; set; } = new();
    public List<AiService> Services { get; set; } = [];
    public List<AiSlot> FreeSlots { get; set; } = [];
    public List<AiCenter> Centers { get; set; } = [];
    public List<AiVehicle> Vehicles { get; set; } = [];
    public List<AiBooking> Bookings { get; set; } = [];
    public List<AiMessage> Messages { get; set; } = [];
}

public sealed class AiStoreAndCustomer
{
    public int ProviderId { get; set; }
    public string ProviderName { get; set; } = "";
    public string? ProviderPhone { get; set; }
    public string? ProviderAddress { get; set; }
    public string? ProviderDescription { get; set; }
    public string? CategoryName { get; set; }
    public decimal AverageRating { get; set; }
    public int CustomerId { get; set; }
    public string CustomerName { get; set; } = "";
}

public sealed class AiService
{
    public string Name { get; set; } = "";
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public int? Duration { get; set; }
}

public sealed class AiSlot
{
    public DateTime SlotDate { get; set; }
    public TimeSpan SlotTime { get; set; }
}

public sealed class AiCenter
{
    public string CenterName { get; set; } = "";
    public string? ContactInfo { get; set; }
    public string? Street { get; set; }
    public string? City { get; set; }
    public string? Area { get; set; }
}

public sealed class AiVehicle
{
    public string? Brand { get; set; }
    public string? Model { get; set; }
    public int? PublishYear { get; set; }
    public string? VehicleCharacter { get; set; }
}

public sealed class AiBooking
{
    public int BookingId { get; set; }
    public string Status { get; set; } = "";
    public DateTime ScheduledDate { get; set; }
    public TimeSpan ScheduledTime { get; set; }
    public string ServiceName { get; set; } = "";
    public decimal Price { get; set; }
}

public sealed class AiMessage
{
    public string SenderType { get; set; } = "";
    public string MessageText { get; set; } = "";
    public DateTime SentAt { get; set; }
}
