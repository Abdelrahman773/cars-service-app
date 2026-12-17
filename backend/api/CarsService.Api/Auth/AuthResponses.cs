namespace CarsService.Api.Auth;

/// <summary>HandleUnauthorizedResponses: the same JSON for every 401 and 403.</summary>
public static class AuthResponses
{
    public const string NotSignedIn = "You are not signed in, or your session expired. Please log in again.";
    public const string Forbidden = "You are not allowed to do this.";

    public static async Task WriteAsync(HttpResponse response, int statusCode, string message)
    {
        if (response.HasStarted) return;
        response.StatusCode = statusCode;
        await response.WriteAsJsonAsync(new { message });
    }
}
