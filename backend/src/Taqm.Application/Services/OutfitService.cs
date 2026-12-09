using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;

namespace Taqm.Application.Services;

public class OutfitService : IOutfitService
{
    private readonly ITaqmDbContext _db;
    private readonly IGeminiService _gemini;
    private readonly IOutfitSuggestionValidator _validator;
    private readonly IAiQuotaService _quota;

    public OutfitService(
        ITaqmDbContext db,
        IGeminiService gemini,
        IOutfitSuggestionValidator validator,
        IAiQuotaService quota)
    {
        _db = db;
        _gemini = gemini;
        _validator = validator;
        _quota = quota;
    }

    public async Task<GenerateOutfitsResponse> GenerateAsync(Guid userId, GenerateOutfitsRequest request, CancellationToken cancellationToken = default)
    {
        var closet = await _db.Garments
            .AsNoTracking()
            .Where(g => g.UserId == userId && !g.IsDeleted)
            .ToListAsync(cancellationToken);

        var hasUpperLowerOrOnePiece =
            (closet.Any(g => g.Category == GarmentCategory.Tops) && closet.Any(g => g.Category == GarmentCategory.Bottoms)) ||
            closet.Any(g => g.Category == GarmentCategory.OnePiece);
        var hasShoes = closet.Any(g => g.Category == GarmentCategory.Shoes);

        if (!hasUpperLowerOrOnePiece || !hasShoes)
        {
            throw new TaqmException(
                "Add at least one top & bottom (or one-piece) plus shoes to your closet before generating outfits.",
                422,
                "insufficient_closet");
        }

        var remaining = await _quota.EnsureAndConsumeQuotaAsync(userId, AiOperationType.GenerateOutfits, cancellationToken);
        var closetById = closet.ToDictionary(g => g.Id);
        var language = request.Language is "en" ? "en" : "ar";
        var count = Math.Clamp(request.Count, 1, 3);
        var userGender = await _db.Users
            .Where(u => u.Id == userId)
            .Select(u => u.Gender)
            .FirstOrDefaultAsync(cancellationToken) ?? "Unspecified";

        var rawFirst = await _gemini.GenerateOutfitsAsync(
            closet,
            request.Occasion,
            request.WeatherSummary,
            request.TemperatureC,
            request.Preferences,
            language,
            correctionHint: null,
            userGender: userGender,
            count: count,
            cancellationToken: cancellationToken);

        var validation = _validator.Validate(rawFirst, closetById);
        if (validation.ValidOutfits.Count == 0)
        {
            var hint = "Previous attempt failed validation: " + string.Join("; ", validation.Errors)
                + ". Return ONLY valid IDs from the provided closet JSON, ensuring each outfit has (Top + Bottom or OnePiece) AND Shoes.";

            var rawRetry = await _gemini.GenerateOutfitsAsync(
                closet,
                request.Occasion,
                request.WeatherSummary,
                request.TemperatureC,
                request.Preferences,
                language,
                correctionHint: hint,
                userGender: userGender,
                count: count,
                cancellationToken: cancellationToken);

            var retryValidation = _validator.Validate(rawRetry, closetById);
            if (retryValidation.ValidOutfits.Count == 0)
            {
                throw new ExternalServiceException(
                    "AI could not produce a valid outfit combination from your closet right now. Please try again.",
                    502);
            }

            return new GenerateOutfitsResponse(retryValidation.ValidOutfits, remaining);
        }

        return new GenerateOutfitsResponse(validation.ValidOutfits, remaining);
    }

    public async Task<OutfitDto> SaveAsync(Guid userId, SaveOutfitRequest request, CancellationToken cancellationToken = default)
    {
        var requestedIds = request.Items.Select(i => i.GarmentId).Distinct().ToList();
        var ownedIds = await _db.Garments
            .Where(g => g.UserId == userId && !g.IsDeleted && requestedIds.Contains(g.Id))
            .Select(g => g.Id)
            .ToListAsync(cancellationToken);

        if (ownedIds.Count != requestedIds.Count)
            throw new TaqmException("One or more garments do not belong to your closet.", 403, "forbidden_garment");

        var outfitId = request.ClientId ?? Guid.NewGuid();
        var outfit = await _db.Outfits
            .Include(o => o.Items)
            .FirstOrDefaultAsync(o => o.Id == outfitId && o.UserId == userId, cancellationToken);

        if (outfit is null)
        {
            outfit = new Outfit
            {
                Id = outfitId,
                UserId = userId
            };
            _db.Outfits.Add(outfit);
        }
        else
        {
            _db.OutfitItems.RemoveRange(outfit.Items);
            outfit.Items.Clear();
        }

        outfit.Name = request.Name.Trim();
        outfit.Occasion = request.Occasion?.Trim();
        outfit.Reason = request.Reason?.Trim();
        outfit.WeatherSummary = request.WeatherSummary?.Trim();
        outfit.IsAiGenerated = request.IsAiGenerated;
        outfit.IsFavorite = request.IsFavorite;
        outfit.PlannedDate = request.PlannedDate;
        outfit.IsDeleted = false;
        outfit.UpdatedAtUtc = DateTime.UtcNow;

        foreach (var item in request.Items)
        {
            outfit.Items.Add(new OutfitItem
            {
                OutfitId = outfit.Id,
                GarmentId = item.GarmentId,
                SlotType = item.SlotType,
                PositionX = item.PositionX,
                PositionY = item.PositionY,
                Scale = item.Scale,
                RotationDeg = item.RotationDeg,
                ZIndex = item.ZIndex
            });
        }

        await _db.SaveChangesAsync(cancellationToken);

        var saved = await _db.Outfits
            .AsNoTracking()
            .Include(o => o.Items)
            .ThenInclude(i => i.Garment)
            .FirstAsync(o => o.Id == outfit.Id, cancellationToken);

        return saved.ToDto();
    }

    public async Task<IReadOnlyList<OutfitDto>> ListAsync(Guid userId, DateOnly? fromDate = null, DateOnly? toDate = null, CancellationToken cancellationToken = default)
    {
        var query = _db.Outfits
            .AsNoTracking()
            .Include(o => o.Items)
            .ThenInclude(i => i.Garment)
            .Where(o => o.UserId == userId && !o.IsDeleted);

        if (fromDate.HasValue)
            query = query.Where(o => o.PlannedDate >= fromDate.Value);
        if (toDate.HasValue)
            query = query.Where(o => o.PlannedDate <= toDate.Value);

        var outfits = await query
            .OrderByDescending(o => o.UpdatedAtUtc)
            .ToListAsync(cancellationToken);

        return outfits.Select(o => o.ToDto()).ToList();
    }

    public async Task<OutfitDto> UpdatePlannedDateAsync(Guid userId, Guid outfitId, DateOnly? plannedDate, CancellationToken cancellationToken = default)
    {
        var outfit = await _db.Outfits
            .Include(o => o.Items)
            .ThenInclude(i => i.Garment)
            .FirstOrDefaultAsync(o => o.Id == outfitId && o.UserId == userId && !o.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Outfit not found.");

        outfit.PlannedDate = plannedDate;
        outfit.UpdatedAtUtc = DateTime.UtcNow;
        await _db.SaveChangesAsync(cancellationToken);

        return outfit.ToDto();
    }

    public async Task DeleteAsync(Guid userId, Guid outfitId, CancellationToken cancellationToken = default)
    {
        var outfit = await _db.Outfits
            .FirstOrDefaultAsync(o => o.Id == outfitId && o.UserId == userId && !o.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Outfit not found.");

        outfit.IsDeleted = true;
        outfit.UpdatedAtUtc = DateTime.UtcNow;
        await _db.SaveChangesAsync(cancellationToken);
    }
}
