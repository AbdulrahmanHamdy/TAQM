using Taqm.Domain.Enums;

namespace Taqm.Domain.Entities;

public class Outfit : BaseEntity
{
    public Guid UserId { get; set; }
    public User? User { get; set; }

    public string Name { get; set; } = string.Empty;
    public string? Occasion { get; set; }
    public string? Reason { get; set; }
    public string? WeatherSummary { get; set; }
    public bool IsAiGenerated { get; set; }
    public bool IsFavorite { get; set; }
    public DateOnly? PlannedDate { get; set; }
    public bool IsDeleted { get; set; }

    public ICollection<OutfitItem> Items { get; set; } = new List<OutfitItem>();
    public ICollection<WearLog> WearLogs { get; set; } = new List<WearLog>();
}

public class OutfitItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid OutfitId { get; set; }
    public Outfit? Outfit { get; set; }

    public Guid GarmentId { get; set; }
    public Garment? Garment { get; set; }

    public OutfitSlotType SlotType { get; set; }
    public double PositionX { get; set; }
    public double PositionY { get; set; }
    public double Scale { get; set; } = 1.0;
    public double RotationDeg { get; set; }
    public int ZIndex { get; set; }
}
