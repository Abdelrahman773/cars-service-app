using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace CarsService.Api.Ai;

/// <summary>Settings from "Ai:OpenRouter" in appsettings.json (the key comes from user-secrets).</summary>
public sealed class OpenRouterOptions
{
    public const string SectionName = "Ai:OpenRouter";

    /// <summary>"openrouter/free" lets OpenRouter pick one of its free models for each request.</summary>
    public string Model { get; set; } = "openrouter/free";
    public string BaseUrl { get; set; } = "https://openrouter.ai/api/v1";
    public int TimeoutSeconds { get; set; } = 45;
    public string ApiKey { get; set; } = "";
}

/// <summary>
/// Calls OpenRouter (OpenAI-compatible "chat/completions").
/// Free models end with ":free"; "openrouter/free" picks one automatically.
/// </summary>
public sealed class OpenRouterClient : IAiClient
{
    private readonly HttpClient _http;
    private readonly OpenRouterOptions _options;

    public OpenRouterClient(HttpClient http, IOptions<OpenRouterOptions> options)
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
                "The OpenRouter API key is not set. Run run-api.bat and paste the key when it asks.");

        var body = new
        {
            model = _options.Model,
            messages = new object[]
            {
                new { role = "system", content = systemPrompt },
                new { role = "user", content = userPrompt }
            }
        };

        using var request = new HttpRequestMessage(HttpMethod.Post, $"{_options.BaseUrl.TrimEnd('/')}/chat/completions")
        {
            Content = JsonContent.Create(body)
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);
        // Optional, shows the app name on the OpenRouter dashboard
        request.Headers.Add("X-Title", "Cars Service App");

        HttpResponseMessage response;
        try
        {
            response = await _http.SendAsync(request, ct);
        }
        catch (TaskCanceledException ex) when (!ct.IsCancellationRequested)
        {
            throw new AiException("The AI took too long to answer. Try again.", ex);
        }
        catch (HttpRequestException ex)
        {
            throw new AiException("Could not reach OpenRouter. Check the internet connection.", ex);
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
        var message = ReadErrorMessage(json);
        return status switch
        {
            HttpStatusCode.Unauthorized =>
                "OpenRouter refused the API key. Run run-api.bat again and paste the right key.",
            HttpStatusCode.PaymentRequired =>
                $"OpenRouter says this needs credits. Use a free model (ending with :free). {message}",
            HttpStatusCode.TooManyRequests =>
                "The free AI limit was reached for now. Wait a little and try again.",
            HttpStatusCode.NotFound =>
                $"The model '{_options.Model}' was not found. Change Ai:OpenRouter:Model in appsettings.json.",
            _ => $"OpenRouter error {(int)status}: {message}"
        };
    }

    private static string ReadErrorMessage(string json)
    {
        try
        {
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind == JsonValueKind.Object &&
                doc.RootElement.TryGetProperty("error", out var error) &&
                error.ValueKind == JsonValueKind.Object &&
                error.TryGetProperty("message", out var message))
                return message.GetString() ?? "";
        }
        catch (JsonException)
        {
        }
        return json.Length > 300 ? json[..300] : json;
    }

    /// <summary>Reads choices[0].message.content.</summary>
    private static string ExtractText(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var root = doc.RootElement;

        // OpenRouter can answer 200 with an "error" object
        if (root.TryGetProperty("error", out var error) && error.ValueKind == JsonValueKind.Object)
            throw new AiException("OpenRouter error: " +
                (error.TryGetProperty("message", out var m) ? m.GetString() : "unknown"));

        if (root.TryGetProperty("choices", out var choices) &&
            choices.ValueKind == JsonValueKind.Array &&
            choices.GetArrayLength() > 0 &&
            choices[0].TryGetProperty("message", out var message) &&
            message.TryGetProperty("content", out var content) &&
            content.ValueKind == JsonValueKind.String &&
            !string.IsNullOrWhiteSpace(content.GetString()))
            return content.GetString()!;

        throw new AiException("The AI returned an empty answer. Try again.");
    }
}
