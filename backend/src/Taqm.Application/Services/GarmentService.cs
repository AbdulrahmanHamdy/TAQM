using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Taqm.Application.DTOs;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;

namespace Taqm.Application.Services;

public class GarmentService : IGarmentService
{
    private readonly ITaqmDbContext _db;
    private readonly IImageProcessor _imageProcessor;
    private readonly IImageStorageService _storage;
    private readonly IGeminiService _gemini;
    private readonly IAiQuotaService _quota;
    private readonly string _modelName;

    public GarmentService(
        ITaqmDbContext db,
        IImageProcessor imageProcessor,
        IImageStorageService storage,
        IGeminiService gemini,
        IAiQuotaService quota,
        IConfiguration configuration)
    {
        _db = db;
        _imageProcessor = imageProcessor;
        _storage = storage;
        _gemini = gemini;
        _quota = quota;
        _modelName = configuration["Gemini:Model"] ?? "gemini-2.5-flash";
    }

    public async Task<IReadOnlyList<GarmentDto>> ListAsync(Guid userId, GarmentFilterQuery filter, CancellationToken cancellationToken = default)
    {
        var query = _db.Garments
            .AsNoTracking()
            .Where(g => g.UserId == userId && !g.IsDeleted);

        if (filter.Category.HasValue)
            query = query.Where(g => g.Category == filter.Category.Value);

        if (filter.FavoritesOnly == true)
            query = query.Where(g => g.IsFavorite);

        if (!string.IsNullOrWhiteSpace(filter.Color))
        {
            var color = filter.Color.Trim().ToLowerInvariant();
            query = query.Where(g => g.PrimaryColor.ToLower().Contains(color));
        }

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var search = filter.Search.Trim().ToLowerInvariant();
            query = query.Where(g =>
                g.Name.ToLower().Contains(search) ||
                g.SubType.ToLower().Contains(search) ||
                (g.Brand != null && g.Brand.ToLower().Contains(search)));
        }

        var items = await query
            .OrderByDescending(g => g.CreatedAtUtc)
            .ToListAsync(cancellationToken);

        if (!string.IsNullOrWhiteSpace(filter.Season))
        {
            var season = filter.Season.Trim();
            items = items
                .Where(g => g.Seasons.Any(s => string.Equals(s, season, StringComparison.OrdinalIgnoreCase)
                                            || string.Equals(s, "AllSeason", StringComparison.OrdinalIgnoreCase)))
                .ToList();
        }

        return items.Select(g => g.ToDto()).ToList();
    }

    public async Task<GarmentDto> GetByIdAsync(Guid userId, Guid garmentId, CancellationToken cancellationToken = default)
    {
        var garment = await _db.Garments
            .AsNoTracking()
            .FirstOrDefaultAsync(g => g.Id == garmentId && g.UserId == userId && !g.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Garment not found.");

        return garment.ToDto();
    }

    public async Task<GarmentDto> CreateAsync(Guid userId, CreateGarmentRequest request, CancellationToken cancellationToken = default)
    {
        var id = request.ClientId ?? Guid.NewGuid();
        var existing = await _db.Garments.FirstOrDefaultAsync(g => g.Id == id && g.UserId == userId, cancellationToken);
        if (existing is not null)
        {
            existing.Name = request.Name.Trim();
            existing.Category = request.Category;
            existing.SubType = request.SubType.Trim();
            existing.PrimaryColor = request.PrimaryColor.Trim();
            existing.PrimaryColorHex = request.PrimaryColorHex.Trim();
            existing.SecondaryColors = request.SecondaryColors ?? new();
            existing.Pattern = request.Pattern.Trim();
            existing.Seasons = request.Seasons is { Count: > 0 } ? request.Seasons : new() { "AllSeason" };
            existing.Formality = request.Formality;
            existing.StyleTags = request.StyleTags ?? new();
            existing.ImageUrl = !string.IsNullOrWhiteSpace(request.ProcessedImageUrl)
                ? request.ProcessedImageUrl!
                : request.ImageUrl;
            existing.ThumbnailUrl = request.ThumbnailUrl;
            existing.OriginalImageUrl = request.OriginalImageUrl ?? existing.OriginalImageUrl;
            existing.ProcessedImageUrl = request.ProcessedImageUrl ?? existing.ProcessedImageUrl;
            existing.ImageSha256 = request.ImageSha256;
            existing.PurchasePrice = request.PurchasePrice;
            existing.Currency = string.IsNullOrWhiteSpace(request.Currency) ? "EGP" : request.Currency.Trim();
            existing.Brand = request.Brand?.Trim();
            existing.Notes = request.Notes?.Trim();
            existing.IsFavorite = request.IsFavorite;
            existing.IsDeleted = false;
            existing.SyncVersion += 1;
            existing.UpdatedAtUtc = DateTime.UtcNow;

            await _db.SaveChangesAsync(cancellationToken);
            return existing.ToDto();
        }

        var garment = new Garment
        {
            Id = id,
            UserId = userId,
            Name = request.Name.Trim(),
            Category = request.Category,
            SubType = request.SubType.Trim(),
            PrimaryColor = request.PrimaryColor.Trim(),
            PrimaryColorHex = request.PrimaryColorHex.Trim(),
            SecondaryColors = request.SecondaryColors ?? new(),
            Pattern = request.Pattern.Trim(),
            Seasons = request.Seasons is { Count: > 0 } ? request.Seasons : new() { "AllSeason" },
            Formality = request.Formality,
            StyleTags = request.StyleTags ?? new(),
            ImageUrl = !string.IsNullOrWhiteSpace(request.ProcessedImageUrl)
                ? request.ProcessedImageUrl!
                : request.ImageUrl,
            ThumbnailUrl = request.ThumbnailUrl,
            OriginalImageUrl = request.OriginalImageUrl,
            ProcessedImageUrl = request.ProcessedImageUrl ?? request.ImageUrl,
            ImageSha256 = request.ImageSha256,
            PurchasePrice = request.PurchasePrice,
            Currency = string.IsNullOrWhiteSpace(request.Currency) ? "EGP" : request.Currency.Trim(),
            Brand = request.Brand?.Trim(),
            Notes = request.Notes?.Trim(),
            IsFavorite = request.IsFavorite
        };

        _db.Garments.Add(garment);
        await _db.SaveChangesAsync(cancellationToken);
        return garment.ToDto();
    }

    public async Task<GarmentDto> UpdateAsync(Guid userId, Guid garmentId, UpdateGarmentRequest request, CancellationToken cancellationToken = default)
    {
        var garment = await _db.Garments
            .FirstOrDefaultAsync(g => g.Id == garmentId && g.UserId == userId && !g.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Garment not found.");

        garment.Name = request.Name.Trim();
        garment.Category = request.Category;
        garment.SubType = request.SubType.Trim();
        garment.PrimaryColor = request.PrimaryColor.Trim();
        garment.PrimaryColorHex = request.PrimaryColorHex.Trim();
        garment.SecondaryColors = request.SecondaryColors ?? new();
        garment.Pattern = request.Pattern.Trim();
        garment.Seasons = request.Seasons is { Count: > 0 } ? request.Seasons : new() { "AllSeason" };
        garment.Formality = request.Formality;
        garment.StyleTags = request.StyleTags ?? new();
        garment.PurchasePrice = request.PurchasePrice;
        garment.Currency = string.IsNullOrWhiteSpace(request.Currency) ? garment.Currency : request.Currency.Trim();
        garment.Brand = request.Brand?.Trim();
        garment.Notes = request.Notes?.Trim();
        garment.IsFavorite = request.IsFavorite;
        if (!string.IsNullOrWhiteSpace(request.OriginalImageUrl))
            garment.OriginalImageUrl = request.OriginalImageUrl;
        if (!string.IsNullOrWhiteSpace(request.ProcessedImageUrl))
        {
            garment.ProcessedImageUrl = request.ProcessedImageUrl;
            garment.ImageUrl = request.ProcessedImageUrl!;
        }
        garment.SyncVersion += 1;
        garment.UpdatedAtUtc = DateTime.UtcNow;

        await _db.SaveChangesAsync(cancellationToken);
        return garment.ToDto();
    }

    public async Task DeleteAsync(Guid userId, Guid garmentId, CancellationToken cancellationToken = default)
    {
        var garment = await _db.Garments
            .FirstOrDefaultAsync(g => g.Id == garmentId && g.UserId == userId && !g.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Garment not found.");

        garment.IsDeleted = true;
        garment.SyncVersion += 1;
        garment.UpdatedAtUtc = DateTime.UtcNow;

        if (!string.IsNullOrWhiteSpace(garment.ImageUrl))
            await _storage.DeleteAsync(garment.ImageUrl, cancellationToken);
        if (!string.IsNullOrWhiteSpace(garment.ThumbnailUrl))
            await _storage.DeleteAsync(garment.ThumbnailUrl, cancellationToken);
        if (!string.IsNullOrWhiteSpace(garment.OriginalImageUrl) &&
            !string.Equals(garment.OriginalImageUrl, garment.ImageUrl, StringComparison.OrdinalIgnoreCase))
            await _storage.DeleteAsync(garment.OriginalImageUrl, cancellationToken);
        if (!string.IsNullOrWhiteSpace(garment.ProcessedImageUrl) &&
            !string.Equals(garment.ProcessedImageUrl, garment.ImageUrl, StringComparison.OrdinalIgnoreCase))
            await _storage.DeleteAsync(garment.ProcessedImageUrl, cancellationToken);

        await _db.SaveChangesAsync(cancellationToken);
    }

    public async Task<(string ImageUrl, string ThumbnailUrl, string Sha256)> UploadGarmentImageAsync(
        Guid userId,
        Stream imageStream,
        string fileName,
        CancellationToken cancellationToken = default)
    {
        var preservePng = fileName.EndsWith(".png", StringComparison.OrdinalIgnoreCase);
        var processed = await _imageProcessor.ValidateAndStripExifAsync(
            imageStream,
            preserveTransparency: preservePng,
            cancellationToken: cancellationToken);
        var keyBase = $"users/{userId:N}/garments/{Guid.NewGuid():N}";
        var mainKey = $"{keyBase}.{processed.FileExtension}";
        var thumbKey = $"{keyBase}_thumb.{processed.FileExtension}";

        var imageUrl = await _storage.UploadAsync(mainKey, processed.CleanImageBytes, processed.ContentType, cancellationToken);
        var thumbUrl = await _storage.UploadAsync(thumbKey, processed.ThumbnailBytes, processed.ContentType, cancellationToken);

        return (imageUrl, thumbUrl, processed.Sha256Hex);
    }

    public async Task<UploadGarmentImagePairResponse> UploadGarmentImagePairAsync(
        Guid userId,
        Stream? originalStream,
        Stream processedStream,
        CancellationToken cancellationToken = default)
    {
        var processedResult = await _imageProcessor.ValidateAndStripExifAsync(
            processedStream,
            preserveTransparency: true,
            cancellationToken: cancellationToken);

        var idPrefix = $"users/{userId:N}/garments/{Guid.NewGuid():N}";
        var processedKey = $"{idPrefix}_processed.{processedResult.FileExtension}";
        var thumbKey = $"{idPrefix}_thumb.{processedResult.FileExtension}";

        var processedUrl = await _storage.UploadAsync(
            processedKey,
            processedResult.CleanImageBytes,
            processedResult.ContentType,
            cancellationToken);

        var thumbUrl = await _storage.UploadAsync(
            thumbKey,
            processedResult.ThumbnailBytes,
            processedResult.ContentType,
            cancellationToken);

        var originalUrl = processedUrl;
        if (originalStream is not null && originalStream.CanRead)
        {
            var originalResult = await _imageProcessor.ValidateAndStripExifAsync(
                originalStream,
                preserveTransparency: false,
                cancellationToken: cancellationToken);

            var originalKey = $"{idPrefix}_original.{originalResult.FileExtension}";
            originalUrl = await _storage.UploadAsync(
                originalKey,
                originalResult.CleanImageBytes,
                originalResult.ContentType,
                cancellationToken);
        }

        return new UploadGarmentImagePairResponse(
            processedUrl,
            originalUrl,
            processedUrl,
            thumbUrl,
            processedResult.Sha256Hex);
    }

    public async Task<ExtractCleanGarmentResponse> ExtractCleanGarmentAsync(
        Guid userId,
        Stream originalStream,
        Stream? fallbackCutoutStream,
        bool includeAnalysis,
        CancellationToken cancellationToken = default)
    {
        var originalResult = await _imageProcessor.ValidateAndStripExifAsync(
            originalStream,
            preserveTransparency: false,
            cancellationToken: cancellationToken);

        ProcessedImageResult? processedResult = null;
        string method = "original_fallback";

        // 1. Try Gemini image extraction first (removes person/body/clutter -> isolated garment on #FFFFFF)
        await _quota.EnsureAndConsumeQuotaAsync(userId, AiOperationType.AnalyzeGarment, cancellationToken);
        var aiStudioBytes = await _gemini.ExtractIsolatedGarmentAsync(
            originalResult.CleanImageBytes,
            originalResult.ContentType,
            cancellationToken);

        if (aiStudioBytes is { Length: > 0 })
        {
            processedResult = await _imageProcessor.KeyOutStudioBackgroundToPngAsync(aiStudioBytes, cancellationToken);
            method = "gemini_image";
        }
        else if (fallbackCutoutStream is not null && fallbackCutoutStream.CanRead)
        {
            // 2. Keep on-device ML Kit transparent cutout if client provided one
            processedResult = await _imageProcessor.ValidateAndStripExifAsync(
                fallbackCutoutStream,
                preserveTransparency: true,
                cancellationToken: cancellationToken);
            method = "mlkit_cutout";
        }
        else
        {
            // 3. Smart bounding-box crop using Gemini Vision so people/room surroundings are trimmed out
            var bbox = await _gemini.DetectGarmentBoundingBoxAsync(
                originalResult.CleanImageBytes,
                originalResult.ContentType,
                cancellationToken);
            if (bbox.HasValue)
            {
                processedResult = await _imageProcessor.CropToNormalizedBoxAsync(
                    originalResult.CleanImageBytes,
                    bbox.Value.YMin,
                    bbox.Value.XMin,
                    bbox.Value.YMax,
                    bbox.Value.XMax,
                    preserveTransparency: true,
                    cancellationToken: cancellationToken);
                method = "bbox_crop";
            }
            else
            {
                processedResult = originalResult;
            }
        }

        var idPrefix = $"users/{userId:N}/garments/{Guid.NewGuid():N}";
        var originalUrl = await _storage.UploadAsync(
            $"{idPrefix}_original.{originalResult.FileExtension}",
            originalResult.CleanImageBytes,
            originalResult.ContentType,
            cancellationToken);

        var processedUrl = await _storage.UploadAsync(
            $"{idPrefix}_processed.{processedResult.FileExtension}",
            processedResult.CleanImageBytes,
            processedResult.ContentType,
            cancellationToken);

        var thumbUrl = await _storage.UploadAsync(
            $"{idPrefix}_thumb.{processedResult.FileExtension}",
            processedResult.ThumbnailBytes,
            processedResult.ContentType,
            cancellationToken);

        GarmentAnalysisDto? analysis = null;
        if (includeAnalysis)
        {
            var cached = await _db.GarmentAnalysisCaches
                .AsNoTracking()
                .FirstOrDefaultAsync(c => c.ImageSha256 == processedResult.Sha256Hex, cancellationToken);
            if (cached is not null)
            {
                analysis = JsonSerializer.Deserialize<GarmentAnalysisDto>(cached.AnalysisJson);
                if (analysis is not null) analysis = analysis with { FromCache = true };
            }

            if (analysis is null)
            {
                analysis = await _gemini.AnalyzeGarmentAsync(
                    processedResult.CleanImageBytes,
                    processedResult.ContentType,
                    cancellationToken);

                _db.GarmentAnalysisCaches.Add(new GarmentAnalysisCache
                {
                    ImageSha256 = processedResult.Sha256Hex,
                    AnalysisJson = JsonSerializer.Serialize(analysis with { FromCache = false }),
                    ModelName = _modelName
                });
                try { await _db.SaveChangesAsync(cancellationToken); } catch (DbUpdateException) { }
            }
        }

        return new ExtractCleanGarmentResponse(
            processedUrl,
            originalUrl,
            processedUrl,
            thumbUrl,
            processedResult.Sha256Hex,
            method,
            analysis);
    }

    public async Task<GarmentAnalysisDto> AnalyzeImageAsync(
        Guid userId,
        Stream imageStream,
        string contentType,
        CancellationToken cancellationToken = default)
    {
        var processed = await _imageProcessor.ValidateAndStripExifAsync(imageStream, cancellationToken: cancellationToken);

        var cached = await _db.GarmentAnalysisCaches
            .AsNoTracking()
            .FirstOrDefaultAsync(c => c.ImageSha256 == processed.Sha256Hex, cancellationToken);

        if (cached is not null)
        {
            var dto = JsonSerializer.Deserialize<GarmentAnalysisDto>(cached.AnalysisJson);
            if (dto is not null)
                return dto with { FromCache = true };
        }

        await _quota.EnsureAndConsumeQuotaAsync(userId, AiOperationType.AnalyzeGarment, cancellationToken);
        var analysis = await _gemini.AnalyzeGarmentAsync(processed.CleanImageBytes, processed.ContentType, cancellationToken);

        _db.GarmentAnalysisCaches.Add(new GarmentAnalysisCache
        {
            ImageSha256 = processed.Sha256Hex,
            AnalysisJson = JsonSerializer.Serialize(analysis with { FromCache = false }),
            ModelName = _modelName
        });

        try
        {
            await _db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException)
        {
            // Ignore race if another concurrent request cached the same SHA-256 hash.
        }

        return analysis;
    }
}
