namespace CarsService.Api.Customer;

public sealed record VehicleRequest(
    string? Brand,
    string? Model,
    int? PublishYear,
    string? VehicleNumber,
    string? VehicleCharacter);

public sealed record BookingCreateRequest(
    int VehicleId,
    int ServiceId,
    int? CenterId,
    DateTime ScheduledDate,
    DateTime ScheduledTime);

public sealed record VehicleWriteResult(string Status, Dictionary<string, object?>? Row);
