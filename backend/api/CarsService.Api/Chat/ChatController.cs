using CarsService.Api.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CarsService.Api.Chat;

/// <summary>
/// Chat endpoints. Every action only calls ChatService and turns the result into HTTP.
/// Errors come back as { "message": "..." } with the right status code.
/// </summary>
[ApiController]
[Route("api/chat")]
[Authorize(Policy = Policies.CustomerOrProvider)]
public sealed class ChatController : ControllerBase
{
    private readonly ChatService _chat;

    public ChatController(ChatService chat) => _chat = chat;

    /// <summary>Who am I (Customer or Provider + id).</summary>
    [HttpGet("me")]
    public IActionResult GetCurrentUser() => Ok(_chat.GetCurrentUser());

    [HttpGet("conversations")]
    public async Task<IActionResult> ListConversations() =>
        ToResult(await _chat.ListConversationsAsync());

    /// <summary>Open (or create) the chat with a store (customer) or with a customer (store owner).</summary>
    [HttpPost("conversations")]
    public async Task<IActionResult> OpenConversation([FromBody] OpenConversationRequest request) =>
        ToResult(await _chat.OpenConversationAsync(request));

    [HttpGet("conversations/{conversationId:int}")]
    public async Task<IActionResult> GetConversation(int conversationId) =>
        ToResult(await _chat.GetConversationAsync(conversationId));

    /// <summary>Latest messages (oldest first). beforeId = load older messages.</summary>
    [HttpGet("conversations/{conversationId:int}/messages")]
    public async Task<IActionResult> GetMessages(int conversationId, [FromQuery] int? beforeId, [FromQuery] int limit = 50) =>
        ToResult(await _chat.GetMessagesAsync(conversationId, beforeId, limit));

    [HttpPost("conversations/{conversationId:int}/messages")]
    public async Task<IActionResult> SendMessage(int conversationId, [FromBody] SendMessageRequest request) =>
        ToResult(await _chat.SendMessageAsync(conversationId, request));

    [HttpPost("conversations/{conversationId:int}/read")]
    public async Task<IActionResult> MarkAsRead(int conversationId) =>
        ToResult(await _chat.MarkAsReadAsync(conversationId));

    /// <summary>3 AI reply suggestions for the store owner.</summary>
    [HttpGet("conversations/{conversationId:int}/suggestions")]
    public async Task<IActionResult> GetReplySuggestions(int conversationId, CancellationToken ct) =>
        ToResult(await _chat.GetReplySuggestionsAsync(conversationId, ct));

    /// <summary>Store owner's "AI replies for me" switch.</summary>
    [HttpGet("auto-reply")]
    public async Task<IActionResult> GetAutoReply() =>
        ToResult(await _chat.GetAutoReplyAsync());

    [HttpPut("auto-reply")]
    public async Task<IActionResult> SetAutoReply([FromBody] SetAutoReplyRequest request) =>
        ToResult(await _chat.SetAutoReplyAsync(request.Enabled));

    private IActionResult ToResult<T>(ServiceResult<T> result) =>
        result.Ok
            ? Ok(result.Data)
            : StatusCode(result.StatusCode, new { message = result.Error });
}
