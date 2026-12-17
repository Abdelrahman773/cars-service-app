using System.Threading.Channels;
using CarsService.Api.Chat;

namespace CarsService.Api.Ai;

/// <summary>
/// List of conversations waiting for an automatic reply.
/// Sending a message does not wait for the AI: it adds the conversation here and returns.
/// </summary>
public sealed class AutoReplyQueue
{
    private readonly Channel<int> _channel = Channel.CreateUnbounded<int>();

    public void Enqueue(int conversationId) => _channel.Writer.TryWrite(conversationId);

    public IAsyncEnumerable<int> ReadAllAsync(CancellationToken ct) => _channel.Reader.ReadAllAsync(ct);
}

/// <summary>Runs in the background and writes the automatic replies one by one.</summary>
public sealed class AutoReplyWorker : BackgroundService
{
    private readonly AutoReplyQueue _queue;
    private readonly IServiceScopeFactory _scopes;
    private readonly ILogger<AutoReplyWorker> _log;

    public AutoReplyWorker(AutoReplyQueue queue, IServiceScopeFactory scopes, ILogger<AutoReplyWorker> log)
    {
        _queue = queue;
        _scopes = scopes;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        try
        {
            await foreach (var conversationId in _queue.ReadAllAsync(stoppingToken))
            {
                try
                {
                    using var scope = _scopes.CreateScope();
                    var chat = scope.ServiceProvider.GetRequiredService<ChatService>();
                    await chat.RunAutoReplyAsync(conversationId, stoppingToken);
                }
                catch (Exception ex) when (ex is not OperationCanceledException)
                {
                    _log.LogError(ex, "Automatic reply failed for conversation {ConversationId}", conversationId);
                }
            }
        }
        catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
        {
            // the API is shutting down
        }
    }
}
