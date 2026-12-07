using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Enums;

namespace Taqm.Application.Services;

public class FitCheckService : IFitCheckService
{
    private readonly ITaqmDbContext _db;
    private readonly IImageProcessor _imageProcessor;
    private readonly IGeminiService _gemini;
    private readonly IAiQuotaService _quota;

    public FitCheckService(
        ITaqmDbContext db,
        IImageProcessor imageProcessor,
        IGeminiService gemini,
        IAiQuotaService quota)
    {
        _db = db;
        _imageProcessor = imageProcessor;
        _gemini = gemini;
        _quota = quota;
    }

    public async Task<FitCheckAnalysisResponse> AnalyzeFitAsync(
        Guid userId,
        Stream imageStream,
        string occasion,
        string language,
        CancellationToken cancellationToken = default)
    {
        // Validate, re-encode, and strip EXIF/GPS entirely in memory. Never persisted to disk or storage.
        var processed = await _imageProcessor.ValidateAndStripExifAsync(
            imageStream,
            maxBytes: 8 * 1024 * 1024,
            preserveTransparency: false,
            cancellationToken: cancellationToken);

        var safeOccasion = string.IsNullOrWhiteSpace(occasion) ? "Casual" : occasion.Trim();
        var lang = language is "en" ? "en" : "ar";

        var userGender = await _db.Users
            .Where(u => u.Id == userId)
            .Select(u => u.Gender)
            .FirstOrDefaultAsync(cancellationToken) ?? "Unspecified";

        var remaining = await _quota.EnsureAndConsumeQuotaAsync(userId, AiOperationType.FitCheck, cancellationToken);
        var raw = await _gemini.AnalyzeFitCheckAsync(
            processed.CleanImageBytes,
            processed.ContentType,
            safeOccasion,
            lang,
            userGender,
            cancellationToken);

        var normalizedVerdict = string.Equals(raw.Verdict, "LookingGood", StringComparison.OrdinalIgnoreCase)
            ? "LookingGood"
            : "CouldBeBetter";

        return new FitCheckAnalysisResponse(
            normalizedVerdict,
            string.IsNullOrWhiteSpace(raw.Headline)
                ? (normalizedVerdict == "LookingGood"
                    ? (lang == "ar" ? "إطلالتك ممتازة!" : "Looking Good!")
                    : (lang == "ar" ? "فيها لمسات ممكن تتحسن" : "Could Be Even Better"))
                : raw.Headline.Trim(),
            Math.Clamp(raw.CoordinationScore, 1, 10),
            raw.Explanation.Trim(),
            raw.StrongestElements.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()).ToList(),
            raw.Improvements.Select(i => new FitCheckIssueDto(
                i.ItemOrArea.Trim(),
                i.Issue.Trim(),
                i.WhyChangingHelps.Trim(),
                i.PracticalAlternative.Trim())).ToList(),
            raw.StylingTips.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()).ToList(),
            raw.DetectedItems.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()).ToList(),
            remaining);
    }

    public async Task<ImproveOutfitResponse> ImproveFitAsync(
        Guid userId,
        ImproveOutfitRequest request,
        CancellationToken cancellationToken = default)
    {
        var closet = await _db.Garments
            .AsNoTracking()
            .Where(g => g.UserId == userId && !g.IsDeleted)
            .ToListAsync(cancellationToken);

        var lang = request.Language is "en" ? "en" : "ar";

        if (closet.Count == 0)
        {
            var (_, used) = await _quota.GetUsageTodayAsync(userId, cancellationToken);
            return new ImproveOutfitResponse(
                lang == "ar"
                    ? "دولابك فاضي حالياً. أضف قطعك أولاً عشان نقدر نقترحلك بدائل حقيقية من دولابك."
                    : "Your wardrobe has no garments yet. Add pieces to your closet so TAQM can suggest real replacements.",
                HasSuitableReplacements: false,
                NoReplacementReason: lang == "ar"
                    ? "لا توجد قطع في دولابك حالياً للمقارنة والاستبدال."
                    : "No garments found in your wardrobe to match against this outfit.",
                Replacements: new List<WardrobeReplacementDto>(),
                ImprovedOutfitItemIds: new List<Guid>(),
                RemainingDailyQuota: Math.Max(0, 25 - used));
        }

        var userGender = await _db.Users
            .Where(u => u.Id == userId)
            .Select(u => u.Gender)
            .FirstOrDefaultAsync(cancellationToken) ?? "Unspecified";

        var remaining = await _quota.EnsureAndConsumeQuotaAsync(userId, AiOperationType.FitCheck, cancellationToken);
        var closetById = closet.ToDictionary(g => g.Id);

        var raw = await _gemini.ImproveFitFromClosetAsync(
            closet,
            request.Occasion.Trim(),
            request.FitCheckSummary,
            request.DetectedItems ?? new List<string>(),
            lang,
            userGender,
            cancellationToken);

        // Strictly validate EVERY garment ID belongs to the authenticated user's own closet.
        var validReplacements = new List<WardrobeReplacementDto>();
        var seenReplacementIds = new HashSet<Guid>();
        foreach (var rep in raw.Replacements)
        {
            if (!closetById.TryGetValue(rep.GarmentId, out var ownedGarment))
                continue;
            if (!seenReplacementIds.Add(ownedGarment.Id))
                continue;

            validReplacements.Add(new WardrobeReplacementDto(
                ownedGarment.Id,
                string.IsNullOrWhiteSpace(rep.ReplacesItem) ? ownedGarment.Category.ToString() : rep.ReplacesItem.Trim(),
                string.IsNullOrWhiteSpace(rep.Category) ? ownedGarment.Category.ToString() : rep.Category.Trim(),
                rep.Reason.Trim(),
                ownedGarment.ToDto()));
        }

        var validOutfitIds = raw.ImprovedOutfitItemIds
            .Where(closetById.ContainsKey)
            .Distinct()
            .ToList();

        foreach (var rep in validReplacements)
        {
            if (!validOutfitIds.Contains(rep.GarmentId))
                validOutfitIds.Add(rep.GarmentId);
        }

        var hasReplacements = validReplacements.Count > 0;
        var noReplacementReason = hasReplacements
            ? null
            : (!string.IsNullOrWhiteSpace(raw.NoReplacementReason)
                ? raw.NoReplacementReason.Trim()
                : (lang == "ar"
                    ? "مفيش بديل أنسب في دولابك الحالي مقارنة بالطقم اللي لابسه، جرّب تضيف قطع متنوعة أكتر."
                    : "None of the garments currently in your closet would clearly improve on what you are wearing right now."));

        return new ImproveOutfitResponse(
            string.IsNullOrWhiteSpace(raw.Summary)
                ? (noReplacementReason ?? (lang == "ar" ? "بدائل مختارة من دولابك" : "Tailored replacements from your wardrobe"))
                : raw.Summary.Trim(),
            hasReplacements,
            noReplacementReason,
            validReplacements,
            validOutfitIds,
            remaining);
    }
}
