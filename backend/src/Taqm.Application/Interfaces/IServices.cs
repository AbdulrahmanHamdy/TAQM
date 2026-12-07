using Taqm.Application.DTOs;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;

namespace Taqm.Application.Interfaces;

public interface ICurrentUserService
{
    Guid? UserId { get; }
    Guid RequiredUserId { get; }
}

public interface IJwtTokenService
{
    (string Token, DateTime ExpiresAtUtc) GenerateAccessToken(User user);
    string GenerateRefreshToken();
    string HashToken(string token);
}

public interface IPasswordHasher
{
    string HashPassword(string password);
    bool VerifyPassword(string password, string passwordHash);
}

public interface IGoogleTokenValidator
{
    Task<GoogleUserPayload> ValidateIdTokenAsync(string idToken, CancellationToken cancellationToken = default);
}

public record GoogleUserPayload(string SubjectId, string Email, string DisplayName);

public interface IAuthService
{
    Task<AuthResponse> RegisterAsync(RegisterRequest request, CancellationToken cancellationToken = default);
    Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken cancellationToken = default);
    Task<AuthResponse> GoogleSignInAsync(GoogleAuthRequest request, CancellationToken cancellationToken = default);
    Task<AuthResponse> RefreshTokenAsync(RefreshTokenRequest request, CancellationToken cancellationToken = default);
    Task<UserProfileDto> GetProfileAsync(Guid userId, CancellationToken cancellationToken = default);
    Task<UserProfileDto> UpdateProfileAsync(Guid userId, UpdateProfileRequest request, CancellationToken cancellationToken = default);
    Task DeleteAccountAsync(Guid userId, CancellationToken cancellationToken = default);
}

public interface IGarmentService
{
    Task<IReadOnlyList<GarmentDto>> ListAsync(Guid userId, GarmentFilterQuery filter, CancellationToken cancellationToken = default);
    Task<GarmentDto> GetByIdAsync(Guid userId, Guid garmentId, CancellationToken cancellationToken = default);
    Task<GarmentDto> CreateAsync(Guid userId, CreateGarmentRequest request, CancellationToken cancellationToken = default);
    Task<GarmentDto> UpdateAsync(Guid userId, Guid garmentId, UpdateGarmentRequest request, CancellationToken cancellationToken = default);
    Task DeleteAsync(Guid userId, Guid garmentId, CancellationToken cancellationToken = default);
    Task<(string ImageUrl, string ThumbnailUrl, string Sha256)> UploadGarmentImageAsync(Guid userId, Stream imageStream, string fileName, CancellationToken cancellationToken = default);
    Task<UploadGarmentImagePairResponse> UploadGarmentImagePairAsync(Guid userId, Stream? originalStream, Stream processedStream, CancellationToken cancellationToken = default);
    Task<ExtractCleanGarmentResponse> ExtractCleanGarmentAsync(Guid userId, Stream originalStream, Stream? fallbackCutoutStream, bool includeAnalysis, CancellationToken cancellationToken = default);
    Task<GarmentAnalysisDto> AnalyzeImageAsync(Guid userId, Stream imageStream, string contentType, CancellationToken cancellationToken = default);
}

public interface IFitCheckService
{
    Task<FitCheckAnalysisResponse> AnalyzeFitAsync(
        Guid userId,
        Stream imageStream,
        string occasion,
        string language,
        CancellationToken cancellationToken = default);

    Task<ImproveOutfitResponse> ImproveFitAsync(
        Guid userId,
        ImproveOutfitRequest request,
        CancellationToken cancellationToken = default);
}

public interface IOutfitService
{
    Task<GenerateOutfitsResponse> GenerateAsync(Guid userId, GenerateOutfitsRequest request, CancellationToken cancellationToken = default);
    Task<OutfitDto> SaveAsync(Guid userId, SaveOutfitRequest request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<OutfitDto>> ListAsync(Guid userId, DateOnly? fromDate = null, DateOnly? toDate = null, CancellationToken cancellationToken = default);
    Task<OutfitDto> UpdatePlannedDateAsync(Guid userId, Guid outfitId, DateOnly? plannedDate, CancellationToken cancellationToken = default);
    Task DeleteAsync(Guid userId, Guid outfitId, CancellationToken cancellationToken = default);
}

public interface IWearLogService
{
    Task<IReadOnlyList<WearLogDto>> ListAsync(Guid userId, DateOnly? fromDate = null, DateOnly? toDate = null, CancellationToken cancellationToken = default);
    Task<WearLogDto> CreateAsync(Guid userId, CreateWearLogRequest request, CancellationToken cancellationToken = default);
    Task DeleteAsync(Guid userId, Guid wearLogId, CancellationToken cancellationToken = default);
}

public interface IStatsService
{
    Task<WardrobeStatsDto> GetStatsAsync(Guid userId, CancellationToken cancellationToken = default);
}

public interface ISyncService
{
    Task<SyncResponse> SyncAsync(Guid userId, SyncRequest request, CancellationToken cancellationToken = default);
}

public interface IGeminiService
{
    Task<GarmentAnalysisDto> AnalyzeGarmentAsync(byte[] cleanImageBytes, string mimeType, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<RawOutfitSuggestion>> GenerateOutfitsAsync(
        IReadOnlyList<Garment> closetItems,
        string occasion,
        string? weatherSummary,
        double? temperatureC,
        string? preferences,
        string language,
        string? correctionHint = null,
        string userGender = "Unspecified",
        int count = 1,
        CancellationToken cancellationToken = default);

    Task<RawFitCheckAnalysis> AnalyzeFitCheckAsync(
        byte[] cleanImageBytes,
        string mimeType,
        string occasion,
        string language,
        string userGender = "Unspecified",
        CancellationToken cancellationToken = default);

    Task<RawImproveOutfitResult> ImproveFitFromClosetAsync(
        IReadOnlyList<Garment> closetItems,
        string occasion,
        string? fitCheckSummary,
        IReadOnlyList<string> detectedItems,
        string language,
        string userGender = "Unspecified",
        CancellationToken cancellationToken = default);

    Task<byte[]?> ExtractIsolatedGarmentAsync(
        byte[] cleanImageBytes,
        string mimeType,
        CancellationToken cancellationToken = default);

    Task<(int YMin, int XMin, int YMax, int XMax)?> DetectGarmentBoundingBoxAsync(
        byte[] cleanImageBytes,
        string mimeType,
        CancellationToken cancellationToken = default);
}

public record RawOutfitSuggestion(string Name, List<Guid> ItemIds, string Reason);

public record RawFitCheckIssue(
    string ItemOrArea,
    string Issue,
    string WhyChangingHelps,
    string PracticalAlternative);

public record RawFitCheckAnalysis(
    string Verdict,
    string Headline,
    int CoordinationScore,
    string Explanation,
    List<string> StrongestElements,
    List<RawFitCheckIssue> Improvements,
    List<string> StylingTips,
    List<string> DetectedItems);

public record RawWardrobeReplacement(
    Guid GarmentId,
    string ReplacesItem,
    string Category,
    string Reason);

public record RawImproveOutfitResult(
    string Summary,
    bool HasSuitableReplacements,
    string? NoReplacementReason,
    List<RawWardrobeReplacement> Replacements,
    List<Guid> ImprovedOutfitItemIds);

public interface IAiQuotaService
{
    Task<(int Limit, int Used)> GetUsageTodayAsync(Guid userId, CancellationToken cancellationToken = default);
    Task<int> EnsureAndConsumeQuotaAsync(Guid userId, AiOperationType operationType, CancellationToken cancellationToken = default);
}

public interface IImageStorageService
{
    Task<string> UploadAsync(string objectKey, byte[] content, string contentType, CancellationToken cancellationToken = default);
    Task DeleteAsync(string publicUrl, CancellationToken cancellationToken = default);
    Task DeleteUserFolderAsync(Guid userId, CancellationToken cancellationToken = default);
}

public interface IImageProcessor
{
    Task<ProcessedImageResult> ValidateAndStripExifAsync(
        Stream inputStream,
        int maxBytes = 8 * 1024 * 1024,
        bool preserveTransparency = false,
        CancellationToken cancellationToken = default);

    Task<ProcessedImageResult> KeyOutStudioBackgroundToPngAsync(
        byte[] studioImageBytes,
        CancellationToken cancellationToken = default);

    Task<ProcessedImageResult> CropToNormalizedBoxAsync(
        byte[] imageBytes,
        int yMin,
        int xMin,
        int yMax,
        int xMax,
        bool preserveTransparency = false,
        CancellationToken cancellationToken = default);
}

public record ProcessedImageResult(
    byte[] CleanImageBytes,
    byte[] ThumbnailBytes,
    string ContentType,
    string FileExtension,
    string Sha256Hex);
