using Taqm.Domain.Enums;

namespace Taqm.Application.DTOs;

public record GenerateOutfitsRequest(
    string Occasion,
    string? WeatherSummary,
    double? TemperatureC,
    string? Preferences,
    string? Language = "ar",
    int Count = 1);

public record OutfitSuggestionDto(
    string Name,
    List<Guid> ItemIds,
    string Reason,
    List<GarmentDto> Items);

public record GenerateOutfitsResponse(
    List<OutfitSuggestionDto> Outfits,
    int RemainingDailyQuota);

public record OutfitItemInput(
    Guid GarmentId,
    OutfitSlotType SlotType,
    double PositionX,
    double PositionY,
    double Scale = 1.0,
    double RotationDeg = 0.0,
    int ZIndex = 0);

public record SaveOutfitRequest(
    Guid? ClientId,
    string Name,
    string? Occasion,
    string? Reason,
    string? WeatherSummary,
    bool IsAiGenerated,
    bool IsFavorite,
    DateOnly? PlannedDate,
    List<OutfitItemInput> Items);

public record OutfitItemDto(
    Guid Id,
    Guid GarmentId,
    OutfitSlotType SlotType,
    double PositionX,
    double PositionY,
    double Scale,
    double RotationDeg,
    int ZIndex,
    GarmentDto? Garment);

public record OutfitDto(
    Guid Id,
    string Name,
    string? Occasion,
    string? Reason,
    string? WeatherSummary,
    bool IsAiGenerated,
    bool IsFavorite,
    DateOnly? PlannedDate,
    DateTime CreatedAtUtc,
    DateTime UpdatedAtUtc,
    List<OutfitItemDto> Items);
