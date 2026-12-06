using Taqm.Application.DTOs;
using Taqm.Domain.Entities;

namespace Taqm.Application.Services;

public static class MappingExtensions
{
    public static GarmentDto ToDto(this Garment g) => new(
        g.Id,
        g.Name,
        g.Category,
        g.SubType,
        g.PrimaryColor,
        g.PrimaryColorHex,
        g.SecondaryColors,
        g.Pattern,
        g.Seasons,
        g.Formality,
        g.StyleTags,
        g.ImageUrl,
        g.ThumbnailUrl,
        g.PurchasePrice,
        g.Currency,
        g.Brand,
        g.Notes,
        g.IsFavorite,
        g.WearCount,
        g.LastWornAtUtc,
        g.SyncVersion,
        g.CreatedAtUtc,
        g.UpdatedAtUtc,
        g.OriginalImageUrl,
        g.ProcessedImageUrl);

    public static OutfitDto ToDto(this Outfit o) => new(
        o.Id,
        o.Name,
        o.Occasion,
        o.Reason,
        o.WeatherSummary,
        o.IsAiGenerated,
        o.IsFavorite,
        o.PlannedDate,
        o.CreatedAtUtc,
        o.UpdatedAtUtc,
        o.Items
            .OrderBy(i => i.ZIndex)
            .Select(i => new OutfitItemDto(
                i.Id,
                i.GarmentId,
                i.SlotType,
                i.PositionX,
                i.PositionY,
                i.Scale,
                i.RotationDeg,
                i.ZIndex,
                i.Garment is { IsDeleted: false } ? i.Garment.ToDto() : null))
            .ToList());
}
