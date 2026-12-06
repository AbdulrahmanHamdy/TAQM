namespace Taqm.Application.DTOs;

public record FitCheckIssueDto(
    string ItemOrArea,
    string Issue,
    string WhyChangingHelps,
    string PracticalAlternative);

public record FitCheckAnalysisResponse(
    string Verdict, // LookingGood | CouldBeBetter
    string Headline,
    int CoordinationScore,
    string Explanation,
    List<string> StrongestElements,
    List<FitCheckIssueDto> Improvements,
    List<string> StylingTips,
    List<string> DetectedItems,
    int RemainingDailyQuota);

public record ImproveOutfitRequest(
    string Occasion,
    string? FitCheckSummary,
    List<string>? DetectedItems,
    string Language = "ar");

public record WardrobeReplacementDto(
    Guid GarmentId,
    string ReplacesItem,
    string Category,
    string Reason,
    GarmentDto Garment);

public record ImproveOutfitResponse(
    string Summary,
    bool HasSuitableReplacements,
    string? NoReplacementReason,
    List<WardrobeReplacementDto> Replacements,
    List<Guid> ImprovedOutfitItemIds,
    int RemainingDailyQuota);
