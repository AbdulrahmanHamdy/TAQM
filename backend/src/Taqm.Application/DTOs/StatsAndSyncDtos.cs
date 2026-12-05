namespace Taqm.Application.DTOs;

public record CreateWearLogRequest(
    Guid? ClientId,
    Guid? OutfitId,
    Guid? GarmentId,
    DateOnly WornDate,
    string? Notes,
    double? WeatherTempC,
    string? WeatherCondition);

public record WearLogDto(
    Guid Id,
    Guid? OutfitId,
    Guid? GarmentId,
    string? OutfitName,
    string? GarmentName,
    string? GarmentImageUrl,
    DateOnly WornDate,
    string? Notes,
    double? WeatherTempC,
    string? WeatherCondition,
    DateTime CreatedAtUtc);

public record CategoryWearStatDto(
    string Category,
    int GarmentCount,
    int TotalWears);

public record GarmentCostPerWearDto(
    Guid GarmentId,
    string Name,
    string ImageUrl,
    decimal PurchasePrice,
    string Currency,
    int WearCount,
    decimal CostPerWear);

public record WardrobeStatsDto(
    int TotalGarments,
    int TotalOutfits,
    int TotalWearLogs,
    int Unworn30DaysCount,
    List<GarmentDto> MostWornGarments,
    List<GarmentDto> UnwornOver30Days,
    List<CategoryWearStatDto> CategoryBreakdown,
    List<GarmentCostPerWearDto> CostPerWearTop);

public record SyncMutationDto(
    string EntityType, // "garment" | "outfit" | "wearlog"
    string Action,     // "upsert" | "delete"
    Guid EntityId,
    DateTime ClientUpdatedAtUtc,
    string? PayloadJson);

public record SyncRequest(
    DateTime? LastSyncedAtUtc,
    List<SyncMutationDto> Mutations);

public record SyncResponse(
    DateTime ServerTimeUtc,
    List<GarmentDto> Garments,
    List<Guid> DeletedGarmentIds,
    List<OutfitDto> Outfits,
    List<Guid> DeletedOutfitIds,
    List<WearLogDto> WearLogs,
    List<Guid> DeletedWearLogIds,
    int AppliedMutationsCount);
