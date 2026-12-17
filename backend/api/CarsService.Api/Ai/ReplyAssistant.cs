using System.Globalization;
using System.Text;
using System.Text.Json;
using CarsService.Api.Chat;

namespace CarsService.Api.Ai;

/// <summary>
/// Turns the store's data + the conversation into a prompt, asks the AI,
/// and reads its answer. Used for reply suggestions and automatic replies.
/// </summary>
public sealed class ReplyAssistant
{
    private const int SuggestionCount = 3;

    // The fixed instructions (the "prompt") sent with every request
    private const string SystemPrompt = """
        You are the chat assistant of a car maintenance store on "هتدورها هنورها",
        a platform in Egypt that connects car owners with maintenance stores.
        You write chat replies on behalf of the store to one of its customers.

        Rules:
        - Use ONLY the store data you are given: services, prices (EGP), durations,
          free time slots, centers, the customer's cars and bookings.
          Never invent a price, service, time slot, address, discount or promise.
        - If the answer is not in the data, say the store owner will confirm it soon.
        - You cannot book, cancel or change bookings. To book, tell the customer to
          choose a free time from the booking page in the app.
        - Reply in the same language as the customer's last message.
          If it is Arabic, write in Egyptian colloquial Arabic.
        - Keep replies short (1 to 3 sentences), friendly and polite.
        - Never share personal data (phone numbers of mechanics, national IDs, other customers).
        - Answer with JSON only, exactly in the format you are asked for.
        """;

    private readonly IAiClient _ai;

    public ReplyAssistant(IAiClient ai) => _ai = ai;

    /// <summary>3 different short replies the store owner can send now.</summary>
    public async Task<IReadOnlyList<string>> SuggestRepliesAsync(AiContext context, CancellationToken ct = default)
    {
        var prompt = BuildPrompt(context) + $$"""

            TASK:
            Write {{SuggestionCount}} different replies the store owner could send now, as the next message.
            Make them different in approach (for example: answer directly, ask a question, offer a time).
            Return JSON: {"suggestions": ["...", "...", "..."]}
            """;

        var raw = await _ai.GenerateJsonAsync(SystemPrompt, prompt, ct);
        var suggestions = ParseSuggestions(raw);

        if (suggestions.Count == 0)
            throw new AiException("The AI answer could not be read. Try again.");

        return suggestions;
    }

    /// <summary>One reply the AI sends by itself while the store's switch is on.</summary>
    public async Task<string> WriteAutoReplyAsync(AiContext context, CancellationToken ct = default)
    {
        var prompt = BuildPrompt(context) + """

            TASK:
            The store owner is busy. Write the store's next reply to the customer's last message.
            Return JSON: {"reply": "..."}
            """;

        var raw = await _ai.GenerateJsonAsync(SystemPrompt, prompt, ct);
        var reply = ParseReply(raw);

        if (string.IsNullOrWhiteSpace(reply))
            throw new AiException("The AI answer could not be read.");

        return reply.Length > ChatService.MaxMessageLength ? reply[..ChatService.MaxMessageLength] : reply;
    }

    // ------------------------------------------------------------------
    // Prompt
    // ------------------------------------------------------------------

    private static string BuildPrompt(AiContext c)
    {
        var en = CultureInfo.InvariantCulture;
        var s = new StringBuilder();
        var info = c.Info;

        s.AppendLine($"NOW: {DateTime.Now.ToString("dddd yyyy-MM-dd HH:mm", en)}");
        s.AppendLine();

        s.AppendLine("STORE:");
        s.AppendLine($"- Name: {info.ProviderName}");
        if (!string.IsNullOrWhiteSpace(info.CategoryName)) s.AppendLine($"- Type: {info.CategoryName}");
        if (!string.IsNullOrWhiteSpace(info.ProviderDescription)) s.AppendLine($"- About: {info.ProviderDescription}");
        if (!string.IsNullOrWhiteSpace(info.ProviderAddress)) s.AppendLine($"- Address: {info.ProviderAddress}");
        if (!string.IsNullOrWhiteSpace(info.ProviderPhone)) s.AppendLine($"- Store phone: {info.ProviderPhone}");
        if (info.AverageRating > 0) s.AppendLine($"- Average rating: {info.AverageRating.ToString("0.0", en)} / 5");
        s.AppendLine();

        s.AppendLine("CENTERS (branches):");
        if (c.Centers.Count == 0) s.AppendLine("- none listed");
        foreach (var center in c.Centers)
            s.AppendLine($"- {center.CenterName}: {Join(center.Street, center.Area, center.City)}" +
                         (string.IsNullOrWhiteSpace(center.ContactInfo) ? "" : $", phone {center.ContactInfo}"));
        s.AppendLine();

        s.AppendLine("SERVICES:");
        if (c.Services.Count == 0) s.AppendLine("- none listed");
        foreach (var service in c.Services)
            s.AppendLine($"- {service.Name}: {service.Price.ToString("0.##", en)} EGP" +
                         (service.Duration is int minutes ? $", about {minutes} minutes" : "") +
                         (string.IsNullOrWhiteSpace(service.Description) ? "" : $" ({service.Description})"));
        s.AppendLine();

        s.AppendLine("FREE TIME SLOTS (the only times that can be offered):");
        if (c.FreeSlots.Count == 0) s.AppendLine("- no free slots right now");
        foreach (var slot in c.FreeSlots)
            s.AppendLine($"- {slot.SlotDate.ToString("dddd yyyy-MM-dd", en)} at {slot.SlotTime:hh\\:mm}");
        s.AppendLine();

        s.AppendLine($"CUSTOMER: {info.CustomerName}");
        s.AppendLine("Customer's cars:");
        if (c.Vehicles.Count == 0) s.AppendLine("- none listed");
        foreach (var car in c.Vehicles)
            s.AppendLine($"- {Join(car.Brand, car.Model, car.PublishYear?.ToString(en), car.VehicleCharacter)}");
        s.AppendLine("Customer's bookings with this store:");
        if (c.Bookings.Count == 0) s.AppendLine("- none");
        foreach (var b in c.Bookings)
            s.AppendLine($"- #{b.BookingId} {b.ServiceName}, {b.ScheduledDate.ToString("yyyy-MM-dd", en)} " +
                         $"{b.ScheduledTime:hh\\:mm}, status {b.Status}, {b.Price.ToString("0.##", en)} EGP");
        s.AppendLine();

        s.AppendLine("CONVERSATION (oldest first):");
        if (c.Messages.Count == 0) s.AppendLine("(no messages yet)");
        foreach (var m in c.Messages)
        {
            var who = m.SenderType switch
            {
                "Customer" => "Customer",
                "AI" => "Store (automatic reply)",
                _ => "Store"
            };
            s.AppendLine($"[{who}] {m.MessageText}");
        }

        return s.ToString();
    }

    private static string Join(params string?[] parts) =>
        string.Join(", ", parts.Where(p => !string.IsNullOrWhiteSpace(p)));

    // ------------------------------------------------------------------
    // Reading the AI answer
    // ------------------------------------------------------------------

    private static List<string> ParseSuggestions(string raw)
    {
        var json = StripCodeFence(raw);
        var result = new List<string>();

        try
        {
            using var doc = JsonDocument.Parse(json);
            var root = doc.RootElement;
            JsonElement array = default;
            if (root.ValueKind == JsonValueKind.Array)
                array = root;
            else if (root.ValueKind == JsonValueKind.Object && root.TryGetProperty("suggestions", out var list))
                array = list;

            if (array.ValueKind == JsonValueKind.Array)
                foreach (var item in array.EnumerateArray())
                    if (item.ValueKind == JsonValueKind.String && !string.IsNullOrWhiteSpace(item.GetString()))
                        result.Add(item.GetString()!.Trim());
        }
        catch (JsonException)
        {
            // Not JSON: take one suggestion per line
            result.AddRange(json.Split('\n')
                .Select(line => line.Trim().TrimStart('-', '*', '•', '1', '2', '3', '.', ')', ' ').Trim('"'))
                .Where(line => line.Length > 0));
        }

        return result.Take(SuggestionCount).ToList();
    }

    private static string? ParseReply(string raw)
    {
        var json = StripCodeFence(raw);
        try
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind == JsonValueKind.Object &&
                doc.RootElement.TryGetProperty("reply", out var reply) &&
                reply.ValueKind == JsonValueKind.String)
                return reply.GetString()?.Trim();
            if (doc.RootElement.ValueKind == JsonValueKind.String)
                return doc.RootElement.GetString()?.Trim();
            return null;
        }
        catch (JsonException)
        {
            return json.Trim();
        }
    }

    private static string StripCodeFence(string text)
    {
        var t = text.Trim();
        if (!t.StartsWith("```")) return t;

        var firstLineEnd = t.IndexOf('\n');
        if (firstLineEnd >= 0) t = t[(firstLineEnd + 1)..];
        if (t.EndsWith("```")) t = t[..^3];
        return t.Trim();
    }
}
