using Taqm.Domain.Enums;

namespace Taqm.Domain.Entities;

public class Garment : BaseEntity
{
    public Guid UserId { get; set; }
    public User? User { get; set; }

    public string Name { get; set; } = string.Empty;
    public GarmentCategory Category { get; set; } = GarmentCategory.Tops;
    public string SubType { get; set; } = string.Empty;
    public string PrimaryColor { get; set; } = string.Empty;
    public string PrimaryColorHex { get; set; } = "#163621";
    public List<string> SecondaryColors { get; set; } = new();
    public string Pattern { get; set; } = "Solid";
    public List<string> Seasons { get; set; } = new() { "AllSeason" };
    public int Formality { get; set; } = 3; // 1 (Lounge) to 5 (Formal)
    public List<string> StyleTags { get; set; } = new();

    public string ImageUrl { get; set; } = string.Empty;
    public string? ThumbnailUrl { get; set; }
    public string? OriginalImageUrl { get; set; }
    public string? ProcessedImageUrl { get; set; }
    public string? ImageSha256 { get; set; }

    public decimal? PurchasePrice { get; set; }
    public string Currency { get; set; } = "EGP";
    public string? Brand { get; set; }
    public string? Notes { get; set; }
    public bool IsFavorite { get; set; }

    public int WearCount { get; set; }
    public DateTime? LastWornAtUtc { get; set; }
    public bool IsDeleted { get; set; }
    public long SyncVersion { get; set; } = 1;

    public ICollection<OutfitItem> OutfitItems { get; set; } = new List<OutfitItem>();
    public ICollection<WearLog> WearLogs { get; set; } = new List<WearLog>();
}
