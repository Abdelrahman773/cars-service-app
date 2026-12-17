using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace CarsService.Api.Ai;

/// <summary>Settings from the "Ai" section of appsettings.json (the key comes from user-secrets).</summary>
public sealed class AiOptions
{
    public const string SectionName = "Ai";

    /// <summary>"gemini-flash-latest" always points to Google's newest Flash model.</summary>
    public string Model { get; set; } = "gemini-flash-latest";
    public string BaseUrl { get; set; } = "https://generativelanguage.googleapis.com/v1beta";
    public int TimeoutSeconds { get; set; } = 30;
    public string ApiKey { get; set; } = "";
}

/// <summary>A readable AI problem (no key, limit reached, ...) that can be shown to the user.</summary>
public sealed class AiException : Exception
{
    public AiException(string message, Exception? inner = null) : base(message, inner) { }
}

/// <summary>
/// Any AI company. To change company later, write another class with this
/// interface and change one line in Program.cs.
/// </summary>
public interface IAiClient
{
    bool IsConfigured { get; }

    /// <summary>Sends the instructions + the prompt and returns the model's JSON answer as text.</summary>
    Task<string> GenerateJsonAsync(string systemPrompt, string userPrompt, CancellationToken ct = default);
}

/// <summary>Calls the Gemini API (generateContent) over plain HTTP.</summary>
public sealed class GeminiClient : IAiClient
{
    private readonly HttpClient _http;
    private readonly AiOptions _options;

    public GeminiClient(HttpClient http, IOptions<AiOptions> options)
    {
        _http = http;
        _options = options.Value;
        _http.Timeout = TimeSpan.FromSeconds(Math.Max(5, _options.TimeoutSeconds));
    }

    public bool IsConfigured => !string.IsNullOrWhiteSpace(_options.ApiKey);

    public async Task<string> GenerateJsonAsync(string systemPrompt, string userPrompt, CancellationToken ct = default)
    {
        if (!IsConfigured)
            throw new AiException(
                "The Gemini API key is not set. In the API folder run: dotnet user-secrets set \"Ai:ApiKey\" \"YOUR_KEY\"");

        var url = $"{_options.BaseUrl.TrimEnd('/')}/models/{_options.Model}:generateContent";

        var body = new
        {
            systemInstruction = new { parts = new[] { new { text = systemPrompt } } },
            contents = new[] { new { role = "user", parts = new[] { new { text = userPrompt } } } },
            generationConfig = new { responseMimeType = "application/json" }
        };

        using var request = new HttpRequestMessage(HttpMethod.Post, url)
        {
            Content = JsonContent.Create(body)
        };
        request.Headers.Add("x-goog-api-key", _options.ApiKey);

        HttpResponseMessage response;
        try
        {
            response = await _http.SendAsync(request, ct);
        }
        catch (TaskCanceledException ex) when (!ct.IsCancellationRequested)
        {
            throw new AiException("Gemini took too long to answer. Try again.", ex);
        }
        catch (HttpRequestException ex)
        {
            throw new AiException("Could not reach Gemini. Check the internet connection.", ex);
        }

        using (response)
        {
            var json = await response.Content.ReadAsStringAsync(ct);

            if (!response.IsSuccessStatusCode)
                throw new AiException(DescribeError(response.StatusCode, json));

            return ExtractText(json);
        }
    }

    private string DescribeError(HttpStatusCode status, string json)
    {
        var googleMessage = ReadErrorMessage(json);

        return status switch
        {
            HttpStatusCode.TooManyRequests =>
                "Gemini free limit reached. Wait a minute and try again.",
            HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden =>
                $"Gemini refused the request ({(int)status}): {googleMessage}",
            HttpStatusCode.NotFound =>
                $"Gemini model '{_options.Model}' was not found. Change Ai:Model in appsettings.json.",
            HttpStatusCode.BadRequest when googleMessage.Contains("API key", StringComparison.OrdinalIgnoreCase) =>
                "The Gemini API key is not valid. Check Ai:ApiKey.",
            _ => $"Gemini error {(int)status}: {googleMessage}"
        };
    }

    private static string ReadErrorMessage(string json)
    {
        try
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.TryGetProperty("error", out var error) &&
                error.TryGetProperty("message", out var message))
                return message.GetString() ?? "";
        }
        catch (JsonException)
        {
        }
        return json.Length > 300 ? json[..300] : json;
    }

    /// <summary>Joins the text parts of the first answer (skips the model's "thinking" parts).</summary>
    private static string ExtractText(string json)
    {
        using var doc = JsonDocument.Parse(json);

        if (!doc.RootElement.TryGetProperty("candidates", out var candidates) ||
            candidates.ValueKind != JsonValueKind.Array ||
            candidates.GetArrayLength() == 0)
            throw new AiException("Gemini returned no answer (it may have been blocked by its safety filter).");

        var text = new StringBuilder();
        if (candidates[0].TryGetProperty("content", out var content) &&
            content.TryGetProperty("parts", out var parts) &&
            parts.ValueKind == JsonValueKind.Array)
        {
            foreach (var part in parts.EnumerateArray())
            {
                if (part.TryGetProperty("thought", out var thought) && thought.ValueKind == JsonValueKind.True)
                    continue;
                if (part.TryGetProperty("text", out var value))
                    text.Append(value.GetString());
            }
        }

        if (text.Length == 0)
            throw new AiException("Gemini returned an empty answer.");

        return text.ToString();
    }
}
