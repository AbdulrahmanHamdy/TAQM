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
    DateTime UpdatedAtUtc,
    string? OriginalImageUrl = null,
    string? ProcessedImageUrl = null);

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
    bool IsFavorite = false,
    string? OriginalImageUrl = null,
    string? ProcessedImageUrl = null);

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
    bool IsFavorite,
    string? OriginalImageUrl = null,
    string? ProcessedImageUrl = null);

public record UploadGarmentImagePairResponse(
    string ImageUrl,
    string OriginalImageUrl,
    string ProcessedImageUrl,
    string ThumbnailUrl,
    string Sha256);

public record ExtractCleanGarmentResponse(
    string ImageUrl,
    string OriginalImageUrl,
    string ProcessedImageUrl,
    string ThumbnailUrl,
    string Sha256,
    string ExtractionMethod,
    GarmentAnalysisDto? Analysis);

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
