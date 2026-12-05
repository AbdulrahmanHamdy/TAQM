using Microsoft.EntityFrameworkCore;
using Taqm.Domain.Entities;

namespace Taqm.Application.Interfaces;

public interface ITaqmDbContext
{
    DbSet<User> Users { get; }
    DbSet<Garment> Garments { get; }
    DbSet<Outfit> Outfits { get; }
    DbSet<OutfitItem> OutfitItems { get; }
    DbSet<WearLog> WearLogs { get; }
    DbSet<RefreshToken> RefreshTokens { get; }
    DbSet<AiUsage> AiUsages { get; }
    DbSet<GarmentAnalysisCache> GarmentAnalysisCaches { get; }

    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
