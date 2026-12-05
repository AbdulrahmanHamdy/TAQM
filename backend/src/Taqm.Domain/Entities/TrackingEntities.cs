using Taqm.Domain.Enums;

namespace Taqm.Domain.Entities;

public class WearLog : BaseEntity
{
    public Guid UserId { get; set; }
    public User? User { get; set; }

    public Guid? OutfitId { get; set; }
    public Outfit? Outfit { get; set; }

    public Guid? GarmentId { get; set; }
    public Garment? Garment { get; set; }

    public DateOnly WornDate { get; set; }
    public string? Notes { get; set; }
    public double? WeatherTempC { get; set; }
    public string? WeatherCondition { get; set; }
    public bool IsDeleted { get; set; }
}

public class RefreshToken
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User? User { get; set; }

    public string TokenHash { get; set; } = string.Empty;
    public DateTime ExpiresAtUtc { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? RevokedAtUtc { get; set; }
    public string? ReplacedByTokenHash { get; set; }

    public bool IsActive => RevokedAtUtc is null && DateTime.UtcNow < ExpiresAtUtc;
}

public class AiUsage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public User? User { get; set; }

    public DateOnly UsageDate { get; set; }
    public AiOperationType OperationType { get; set; }
    public int RequestCount { get; set; }
    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;
}

public class GarmentAnalysisCache
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string ImageSha256 { get; set; } = string.Empty;
    public string AnalysisJson { get; set; } = string.Empty;
    public string ModelName { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}
