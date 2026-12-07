using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;

namespace Taqm.Infrastructure.Persistence;

public class TaqmDbContext : DbContext, ITaqmDbContext
{
    public TaqmDbContext(DbContextOptions<TaqmDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<Garment> Garments => Set<Garment>();
    public DbSet<Outfit> Outfits => Set<Outfit>();
    public DbSet<OutfitItem> OutfitItems => Set<OutfitItem>();
    public DbSet<WearLog> WearLogs => Set<WearLog>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<AiUsage> AiUsages => Set<AiUsage>();
    public DbSet<GarmentAnalysisCache> GarmentAnalysisCaches => Set<GarmentAnalysisCache>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        var stringListConverter = new ValueConverter<List<string>, string>(
            v => JsonSerializer.Serialize(v, (JsonSerializerOptions?)null),
            v => string.IsNullOrWhiteSpace(v)
                ? new List<string>()
                : JsonSerializer.Deserialize<List<string>>(v, (JsonSerializerOptions?)null) ?? new List<string>());

        var stringListComparer = new ValueComparer<List<string>>(
            (c1, c2) => c1 != null && c2 != null && c1.SequenceEqual(c2),
            c => c.Aggregate(0, (a, v) => HashCode.Combine(a, v.GetHashCode())),
            c => c.ToList());

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(u => u.Id);
            entity.HasIndex(u => u.Email).IsUnique();
            entity.Property(u => u.Email).HasMaxLength(256).IsRequired();
            entity.Property(u => u.DisplayName).HasMaxLength(80).IsRequired();
            entity.Property(u => u.PreferredLanguage).HasMaxLength(8).IsRequired();
            entity.Property(u => u.Gender).HasMaxLength(16).HasDefaultValue("Unspecified").IsRequired();
            entity.Property(u => u.City).HasMaxLength(80).IsRequired();
            entity.Property(u => u.GoogleSubjectId).HasMaxLength(128);
        });

        modelBuilder.Entity<Garment>(entity =>
        {
            entity.HasKey(g => g.Id);
            entity.HasIndex(g => new { g.UserId, g.IsDeleted, g.UpdatedAtUtc });
            entity.Property(g => g.Name).HasMaxLength(120).IsRequired();
            entity.Property(g => g.SubType).HasMaxLength(60).IsRequired();
            entity.Property(g => g.PrimaryColor).HasMaxLength(40).IsRequired();
            entity.Property(g => g.PrimaryColorHex).HasMaxLength(16).IsRequired();
            entity.Property(g => g.Pattern).HasMaxLength(40).IsRequired();
            entity.Property(g => g.Currency).HasMaxLength(8).IsRequired();
            entity.Property(g => g.Brand).HasMaxLength(80);
            entity.Property(g => g.Notes).HasMaxLength(500);
            entity.Property(g => g.ImageUrl).HasMaxLength(1024).IsRequired();
            entity.Property(g => g.ThumbnailUrl).HasMaxLength(1024);
            entity.Property(g => g.OriginalImageUrl).HasMaxLength(1024);
            entity.Property(g => g.ProcessedImageUrl).HasMaxLength(1024);
            entity.Property(g => g.ImageSha256).HasMaxLength(64);
            entity.Property(g => g.PurchasePrice).HasPrecision(18, 2);

            entity.Property(g => g.SecondaryColors)
                .HasConversion(stringListConverter)
                .Metadata.SetValueComparer(stringListComparer);
            entity.Property(g => g.Seasons)
                .HasConversion(stringListConverter)
                .Metadata.SetValueComparer(stringListComparer);
            entity.Property(g => g.StyleTags)
                .HasConversion(stringListConverter)
                .Metadata.SetValueComparer(stringListComparer);

            entity.HasOne(g => g.User)
                .WithMany(u => u.Garments)
                .HasForeignKey(g => g.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<Outfit>(entity =>
        {
            entity.HasKey(o => o.Id);
            entity.HasIndex(o => new { o.UserId, o.IsDeleted, o.PlannedDate });
            entity.Property(o => o.Name).HasMaxLength(120).IsRequired();
            entity.Property(o => o.Occasion).HasMaxLength(200);
            entity.Property(o => o.Reason).HasMaxLength(600);
            entity.Property(o => o.WeatherSummary).HasMaxLength(150);

            entity.HasOne(o => o.User)
                .WithMany(u => u.Outfits)
                .HasForeignKey(o => o.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<OutfitItem>(entity =>
        {
            entity.HasKey(oi => oi.Id);
            entity.HasOne(oi => oi.Outfit)
                .WithMany(o => o.Items)
                .HasForeignKey(oi => oi.OutfitId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(oi => oi.Garment)
                .WithMany(g => g.OutfitItems)
                .HasForeignKey(oi => oi.GarmentId)
                .OnDelete(DeleteBehavior.NoAction);
        });

        modelBuilder.Entity<WearLog>(entity =>
        {
            entity.HasKey(w => w.Id);
            entity.HasIndex(w => new { w.UserId, w.WornDate });
            entity.Property(w => w.Notes).HasMaxLength(400);
            entity.Property(w => w.WeatherCondition).HasMaxLength(80);

            entity.HasOne(w => w.User)
                .WithMany(u => u.WearLogs)
                .HasForeignKey(w => w.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(w => w.Outfit)
                .WithMany(o => o.WearLogs)
                .HasForeignKey(w => w.OutfitId)
                .OnDelete(DeleteBehavior.NoAction);

            entity.HasOne(w => w.Garment)
                .WithMany(g => g.WearLogs)
                .HasForeignKey(w => w.GarmentId)
                .OnDelete(DeleteBehavior.NoAction);
        });

        modelBuilder.Entity<RefreshToken>(entity =>
        {
            entity.HasKey(r => r.Id);
            entity.HasIndex(r => r.TokenHash).IsUnique();
            entity.Property(r => r.TokenHash).HasMaxLength(128).IsRequired();
            entity.Property(r => r.ReplacedByTokenHash).HasMaxLength(128);

            entity.HasOne(r => r.User)
                .WithMany(u => u.RefreshTokens)
                .HasForeignKey(r => r.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<AiUsage>(entity =>
        {
            entity.HasKey(a => a.Id);
            entity.HasIndex(a => new { a.UserId, a.UsageDate, a.OperationType }).IsUnique();

            entity.HasOne(a => a.User)
                .WithMany(u => u.AiUsages)
                .HasForeignKey(a => a.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<GarmentAnalysisCache>(entity =>
        {
            entity.HasKey(c => c.Id);
            entity.HasIndex(c => c.ImageSha256).IsUnique();
            entity.Property(c => c.ImageSha256).HasMaxLength(64).IsRequired();
            entity.Property(c => c.ModelName).HasMaxLength(80).IsRequired();
        });
    }
}
