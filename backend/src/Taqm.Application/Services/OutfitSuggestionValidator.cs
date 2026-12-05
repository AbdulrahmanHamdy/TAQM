using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;

namespace Taqm.Application.Services;

public record OutfitValidationResult(
    bool IsValid,
    List<OutfitSuggestionDto> ValidOutfits,
    List<string> Errors);

public interface IOutfitSuggestionValidator
{
    OutfitValidationResult Validate(
        IReadOnlyList<RawOutfitSuggestion> rawSuggestions,
        IReadOnlyDictionary<Guid, Garment> userClosetById);
}

public class OutfitSuggestionValidator : IOutfitSuggestionValidator
{
    public OutfitValidationResult Validate(
        IReadOnlyList<RawOutfitSuggestion> rawSuggestions,
        IReadOnlyDictionary<Guid, Garment> userClosetById)
    {
        var errors = new List<string>();
        var validOutfits = new List<OutfitSuggestionDto>();

        if (rawSuggestions.Count == 0)
        {
            errors.Add("Model returned zero outfit suggestions.");
            return new OutfitValidationResult(false, validOutfits, errors);
        }

        foreach (var raw in rawSuggestions.Take(3))
        {
            var distinctIds = raw.ItemIds.Distinct().ToList();
            if (distinctIds.Count == 0)
            {
                errors.Add($"Outfit '{raw.Name}' contained no item IDs.");
                continue;
            }

            var unknownIds = distinctIds.Where(id => !userClosetById.ContainsKey(id)).ToList();
            if (unknownIds.Count > 0)
            {
                errors.Add($"Outfit '{raw.Name}' referenced unknown or unowned item IDs: {string.Join(", ", unknownIds)}.");
                continue;
            }

            var garments = distinctIds.Select(id => userClosetById[id]).ToList();
            var hasTop = garments.Any(g => g.Category == GarmentCategory.Tops);
            var hasBottom = garments.Any(g => g.Category == GarmentCategory.Bottoms);
            var hasOnePiece = garments.Any(g => g.Category == GarmentCategory.OnePiece);
            var hasShoes = garments.Any(g => g.Category == GarmentCategory.Shoes);

            if (!((hasTop && hasBottom) || hasOnePiece))
            {
                errors.Add($"Outfit '{raw.Name}' must include both a Top and a Bottom, or a OnePiece.");
                continue;
            }

            if (!hasShoes)
            {
                errors.Add($"Outfit '{raw.Name}' must include Shoes.");
                continue;
            }

            var name = string.IsNullOrWhiteSpace(raw.Name) ? "طقم مقترح" : raw.Name.Trim();
            var reason = string.IsNullOrWhiteSpace(raw.Reason) ? "تنسيق متناسق من دولابك." : raw.Reason.Trim();

            validOutfits.Add(new OutfitSuggestionDto(
                name,
                distinctIds,
                reason,
                garments.Select(g => g.ToDto()).ToList()));
        }

        var isValid = validOutfits.Count > 0 && errors.Count == 0;
        return new OutfitValidationResult(isValid, validOutfits, errors);
    }
}
