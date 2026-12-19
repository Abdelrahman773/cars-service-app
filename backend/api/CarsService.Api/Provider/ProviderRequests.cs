namespace CarsService.Api.Provider;

public sealed record ProviderProfileRequest(
    string ServiceName,
    string PhoneNumber,
    string ServiceAddress,
    int CategoryId,
    string? Description,
    string? LogoUrl);

public sealed record CenterRequest(
    string CenterName,
    string ContactInfo,
    string Street,
    string City,
    string Area,
    int? UnitNumber);

public sealed record MechanicRequest(
    int CenterId,
    string MechanicName,
    string Specialization,
    string NationalId,
    string? MechanicAddress);

public sealed record ServiceRequest(
    string Name,
    string? Description,
    decimal Price,
    int? Duration,
    int CategoryId);

public sealed record AvailabilitySlotRequest(string Date, string AvailableTime);

public sealed record RejectBookingRequest(string? Reason);
