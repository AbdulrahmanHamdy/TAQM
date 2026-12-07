namespace Taqm.Domain.Entities;

public class User : BaseEntity
{
    public string Email { get; set; } = string.Empty;
    public string? PasswordHash { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string? GoogleSubjectId { get; set; }
    public string PreferredLanguage { get; set; } = "ar";
    public string Gender { get; set; } = "Unspecified";
    public string City { get; set; } = "Cairo";
    public double Latitude { get; set; } = 30.0444;
    public double Longitude { get; set; } = 31.2357;
    public int? DailyAiQuotaOverride { get; set; }

    public ICollection<Garment> Garments { get; set; } = new List<Garment>();
    public ICollection<Outfit> Outfits { get; set; } = new List<Outfit>();
    public ICollection<WearLog> WearLogs { get; set; } = new List<WearLog>();
    public ICollection<RefreshToken> RefreshTokens { get; set; } = new List<RefreshToken>();
    public ICollection<AiUsage> AiUsages { get; set; } = new List<AiUsage>();
}
