using Taqm.Domain.Enums;

namespace Taqm.Application.DTOs;

public record GarmentDto(
    Guid Id,
    string Name,
    GarmentCategory Category,
    string SubType,
    string PrimaryColor,
    string PrimaryColorHex,
    List<string> SecondaryColors,
    string Pattern,
    List<string> Seasons,
    int Formality,
    List<string> StyleTags,
    string ImageUrl,
    string? ThumbnailUrl,
    decimal? PurchasePrice,
    string Currency,
    string? Brand,
    string? Notes,
    bool IsFavorite,
    int WearCount,
    DateTime? LastWornAtUtc,
    long SyncVersion,
    DateTime CreatedAtUtc,
    DateTime UpdatedAtUtc);

public record CreateGarmentRequest(
    Guid? ClientId,
    string Name,
    GarmentCategory Category,
    string SubType,
    string PrimaryColor,
    string PrimaryColorHex,
    List<string>? SecondaryColors,
    string Pattern,
    List<string>? Seasons,
    int Formality,
    List<string>? StyleTags,
    string ImageUrl,
    string? ThumbnailUrl,
    string? ImageSha256,
    decimal? PurchasePrice,
    string? Currency,
    string? Brand,
    string? Notes,
    bool IsFavorite = false);

public record UpdateGarmentRequest(
    string Name,
    GarmentCategory Category,
    string SubType,
    string PrimaryColor,
    string PrimaryColorHex,
    List<string>? SecondaryColors,
    string Pattern,
    List<string>? Seasons,
    int Formality,
    List<string>? StyleTags,
    decimal? PurchasePrice,
    string? Currency,
    string? Brand,
    string? Notes,
    bool IsFavorite);

public record GarmentFilterQuery(
    GarmentCategory? Category = null,
    string? Color = null,
    string? Season = null,
    bool? FavoritesOnly = null,
    string? Search = null);

public record GarmentAnalysisDto(
    string Category,
    string SubType,
    string PrimaryColor,
    string PrimaryColorHex,
    List<string> SecondaryColors,
    string Pattern,
    List<string> Seasons,
    int Formality,
    List<string> StyleTags,
    bool FromCache);
