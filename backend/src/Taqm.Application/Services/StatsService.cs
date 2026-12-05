using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;

namespace Taqm.Application.Services;

public class StatsService : IStatsService
{
    private readonly ITaqmDbContext _db;

    public StatsService(ITaqmDbContext db) => _db = db;

    public async Task<WardrobeStatsDto> GetStatsAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var garments = await _db.Garments
            .AsNoTracking()
            .Where(g => g.UserId == userId && !g.IsDeleted)
            .ToListAsync(cancellationToken);

        var totalOutfits = await _db.Outfits
            .CountAsync(o => o.UserId == userId && !o.IsDeleted, cancellationToken);

        var totalWearLogs = await _db.WearLogs
            .CountAsync(w => w.UserId == userId && !w.IsDeleted, cancellationToken);

        var cutoff = DateTime.UtcNow.AddDays(-30);

        var unwornOver30 = garments
            .Where(g => (g.LastWornAtUtc ?? g.CreatedAtUtc) < cutoff)
            .OrderBy(g => g.LastWornAtUtc ?? g.CreatedAtUtc)
            .Select(g => g.ToDto())
            .ToList();

        var mostWorn = garments
            .Where(g => g.WearCount > 0)
            .OrderByDescending(g => g.WearCount)
            .ThenByDescending(g => g.LastWornAtUtc)
            .Take(8)
            .Select(g => g.ToDto())
            .ToList();

        var categoryBreakdown = garments
            .GroupBy(g => g.Category)
            .Select(grp => new CategoryWearStatDto(
                grp.Key.ToString(),
                grp.Count(),
                grp.Sum(g => g.WearCount)))
            .OrderByDescending(c => c.TotalWears)
            .ToList();

        var costPerWear = garments
            .Where(g => g.PurchasePrice is > 0)
            .Select(g =>
            {
                var divisor = Math.Max(1, g.WearCount);
                var cpw = Math.Round(g.PurchasePrice!.Value / divisor, 2);
                return new GarmentCostPerWearDto(
                    g.Id,
                    g.Name,
                    g.ThumbnailUrl ?? g.ImageUrl,
                    g.PurchasePrice.Value,
                    g.Currency,
                    g.WearCount,
                    cpw);
            })
            .OrderBy(c => c.CostPerWear)
            .Take(10)
            .ToList();

        return new WardrobeStatsDto(
            garments.Count,
            totalOutfits,
            totalWearLogs,
            unwornOver30.Count,
            mostWorn,
            unwornOver30,
            categoryBreakdown,
            costPerWear);
    }
}
