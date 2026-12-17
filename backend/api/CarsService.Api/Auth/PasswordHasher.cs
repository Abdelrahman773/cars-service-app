namespace CarsService.Api.Auth;

/// <summary>
/// HashPassword / VerifyPassword with BCrypt (salt is added automatically).
/// Only the hash is stored in the database, never the password.
/// </summary>
public interface IPasswordHasher
{
    string Hash(string password);

    /// <summary>True if the password matches the stored hash. Never throws.</summary>
    bool Verify(string password, string? storedHash);
}

public sealed class BcryptPasswordHasher : IPasswordHasher
{
    private const int WorkFactor = 11;

    public string Hash(string password) => BCrypt.Net.BCrypt.HashPassword(password, WorkFactor);

    public bool Verify(string password, string? storedHash)
    {
        if (string.IsNullOrEmpty(password) || string.IsNullOrEmpty(storedHash))
            return false;
        try
        {
            return BCrypt.Net.BCrypt.Verify(password, storedHash);
        }
        catch (Exception)
        {
            // the stored value is not a BCrypt hash
            return false;
        }
    }
}
