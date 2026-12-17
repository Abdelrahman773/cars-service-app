namespace CarsService.Api.Chat;

/// <summary>Either the data, or an HTTP status code with an error message.</summary>
public sealed record ServiceResult<T>(T? Data, int StatusCode, string? Error)
{
    public bool Ok => Error is null;

    public static ServiceResult<T> Success(T data) => new(data, StatusCodes.Status200OK, null);

    public static ServiceResult<T> Fail(int statusCode, string error) => new(default, statusCode, error);
}
