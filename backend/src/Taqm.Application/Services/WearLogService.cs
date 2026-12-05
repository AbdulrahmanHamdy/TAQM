using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;

namespace Taqm.Application.Services;

public class WearLogService : IWearLogService
{
    private readonly ITaqmDbContext _db;

    public WearLogService(ITaqmDbContext db) => _db = db;

    public async Task<IReadOnlyList<WearLogDto>> ListAsync(Guid userId, DateOnly? fromDate = null, DateOnly? toDate = null, CancellationToken cancellationToken = default)
    {
        var query = _db.WearLogs
            .AsNoTracking()
            .Include(w => w.Outfit)
            .Include(w => w.Garment)
            .Where(w => w.UserId == userId && !w.IsDeleted);

        if (fromDate.HasValue)
            query = query.Where(w => w.WornDate >= fromDate.Value);
        if (toDate.HasValue)
            query = query.Where(w => w.WornDate <= toDate.Value);

        var logs = await query
            .OrderByDescending(w => w.WornDate)
            .ThenByDescending(w => w.CreatedAtUtc)
            .ToListAsync(cancellationToken);

        return logs.Select(MapDto).ToList();
    }

    public async Task<WearLogDto> CreateAsync(Guid userId, CreateWearLogRequest request, CancellationToken cancellationToken = default)
    {
        var affectedGarments = new List<Garment>();

        if (request.OutfitId.HasValue)
        {
            var outfit = await _db.Outfits
                .Include(o => o.Items)
                .ThenInclude(i => i.Garment)
                .FirstOrDefaultAsync(o => o.Id == request.OutfitId.Value && o.UserId == userId && !o.IsDeleted, cancellationToken)
                ?? throw new NotFoundException("Outfit not found.");

            affectedGarments.AddRange(outfit.Items
                .Where(i => i.Garment is { IsDeleted: false })
                .Select(i => i.Garment!));
        }

        if (request.GarmentId.HasValue)
        {
            var garment = await _db.Garments
                .FirstOrDefaultAsync(g => g.Id == request.GarmentId.Value && g.UserId == userId && !g.IsDeleted, cancellationToken)
                ?? throw new NotFoundException("Garment not found.");

            if (affectedGarments.All(g => g.Id != garment.Id))
                affectedGarments.Add(garment);
        }

        var wornUtc = request.WornDate.ToDateTime(TimeOnly.FromDateTime(DateTime.UtcNow), DateTimeKind.Utc);
        foreach (var g in affectedGarments)
        {
            g.WearCount += 1;
            if (!g.LastWornAtUtc.HasValue || wornUtc > g.LastWornAtUtc.Value)
                g.LastWornAtUtc = wornUtc;
            g.UpdatedAtUtc = DateTime.UtcNow;
            g.SyncVersion += 1;
        }

        var log = new WearLog
        {
            Id = request.ClientId ?? Guid.NewGuid(),
            UserId = userId,
            OutfitId = request.OutfitId,
            GarmentId = request.GarmentId,
            WornDate = request.WornDate,
            Notes = request.Notes?.Trim(),
            WeatherTempC = request.WeatherTempC,
            WeatherCondition = request.WeatherCondition?.Trim()
        };

        _db.WearLogs.Add(log);
        await _db.SaveChangesAsync(cancellationToken);

        var saved = await _db.WearLogs
            .AsNoTracking()
            .Include(w => w.Outfit)
            .Include(w => w.Garment)
            .FirstAsync(w => w.Id == log.Id, cancellationToken);

        return MapDto(saved);
    }

    public async Task DeleteAsync(Guid userId, Guid wearLogId, CancellationToken cancellationToken = default)
    {
        var log = await _db.WearLogs
            .FirstOrDefaultAsync(w => w.Id == wearLogId && w.UserId == userId && !w.IsDeleted, cancellationToken)
            ?? throw new NotFoundException("Wear log not found.");

        log.IsDeleted = true;
        log.UpdatedAtUtc = DateTime.UtcNow;
        await _db.SaveChangesAsync(cancellationToken);
    }

    private static WearLogDto MapDto(WearLog w) => new(
        w.Id,
        w.OutfitId,
        w.GarmentId,
        w.Outfit?.Name,
        w.Garment?.Name,
        w.Garment?.ThumbnailUrl ?? w.Garment?.ImageUrl,
        w.WornDate,
        w.Notes,
        w.WeatherTempC,
        w.WeatherCondition,
        w.CreatedAtUtc);
}
