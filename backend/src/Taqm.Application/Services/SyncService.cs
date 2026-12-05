using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;

namespace Taqm.Application.Services;

public class SyncService : ISyncService
{
    private readonly ITaqmDbContext _db;
    private readonly IGarmentService _garments;
    private readonly IOutfitService _outfits;
    private readonly IWearLogService _wearLogs;
    private static readonly JsonSerializerOptions JsonOpts = new(JsonSerializerDefaults.Web);

    public SyncService(
        ITaqmDbContext db,
        IGarmentService garments,
        IOutfitService outfits,
        IWearLogService wearLogs)
    {
        _db = db;
        _garments = garments;
        _outfits = outfits;
        _wearLogs = wearLogs;
    }

    public async Task<SyncResponse> SyncAsync(Guid userId, SyncRequest request, CancellationToken cancellationToken = default)
    {
        var applied = 0;

        foreach (var mutation in request.Mutations.OrderBy(m => m.ClientUpdatedAtUtc))
        {
            var type = mutation.EntityType.Trim().ToLowerInvariant();
            var action = mutation.Action.Trim().ToLowerInvariant();

            if (type == "garment")
            {
                if (action == "delete")
                {
                    var g = await _db.Garments.FirstOrDefaultAsync(x => x.Id == mutation.EntityId && x.UserId == userId, cancellationToken);
                    if (g is not null && !g.IsDeleted)
                    {
                        await _garments.DeleteAsync(userId, g.Id, cancellationToken);
                        applied++;
                    }
                }
                else if (action == "upsert" && !string.IsNullOrWhiteSpace(mutation.PayloadJson))
                {
                    var req = JsonSerializer.Deserialize<CreateGarmentRequest>(mutation.PayloadJson, JsonOpts);
                    if (req is not null)
                    {
                        await _garments.CreateAsync(userId, req with { ClientId = mutation.EntityId }, cancellationToken);
                        applied++;
                    }
                }
            }
            else if (type == "outfit")
            {
                if (action == "delete")
                {
                    var o = await _db.Outfits.FirstOrDefaultAsync(x => x.Id == mutation.EntityId && x.UserId == userId, cancellationToken);
                    if (o is not null && !o.IsDeleted)
                    {
                        await _outfits.DeleteAsync(userId, o.Id, cancellationToken);
                        applied++;
                    }
                }
                else if (action == "upsert" && !string.IsNullOrWhiteSpace(mutation.PayloadJson))
                {
                    var req = JsonSerializer.Deserialize<SaveOutfitRequest>(mutation.PayloadJson, JsonOpts);
                    if (req is not null)
                    {
                        await _outfits.SaveAsync(userId, req with { ClientId = mutation.EntityId }, cancellationToken);
                        applied++;
                    }
                }
            }
            else if (type == "wearlog")
            {
                if (action == "delete")
                {
                    var w = await _db.WearLogs.FirstOrDefaultAsync(x => x.Id == mutation.EntityId && x.UserId == userId, cancellationToken);
                    if (w is not null && !w.IsDeleted)
                    {
                        await _wearLogs.DeleteAsync(userId, w.Id, cancellationToken);
                        applied++;
                    }
                }
                else if (action == "upsert" && !string.IsNullOrWhiteSpace(mutation.PayloadJson))
                {
                    var req = JsonSerializer.Deserialize<CreateWearLogRequest>(mutation.PayloadJson, JsonOpts);
                    if (req is not null)
                    {
                        var exists = await _db.WearLogs.AnyAsync(w => w.Id == mutation.EntityId && w.UserId == userId, cancellationToken);
                        if (!exists)
                        {
                            await _wearLogs.CreateAsync(userId, req with { ClientId = mutation.EntityId }, cancellationToken);
                            applied++;
                        }
                    }
                }
            }
        }

        var since = request.LastSyncedAtUtc ?? DateTime.MinValue;
        var serverNow = DateTime.UtcNow;

        var changedGarments = await _db.Garments
            .AsNoTracking()
            .Where(g => g.UserId == userId && g.UpdatedAtUtc > since)
            .ToListAsync(cancellationToken);

        var changedOutfits = await _db.Outfits
            .AsNoTracking()
            .Include(o => o.Items)
            .ThenInclude(i => i.Garment)
            .Where(o => o.UserId == userId && o.UpdatedAtUtc > since)
            .ToListAsync(cancellationToken);

        var changedWearLogs = await _db.WearLogs
            .AsNoTracking()
            .Include(w => w.Outfit)
            .Include(w => w.Garment)
            .Where(w => w.UserId == userId && w.UpdatedAtUtc > since)
            .ToListAsync(cancellationToken);

        return new SyncResponse(
            serverNow,
            changedGarments.Where(g => !g.IsDeleted).Select(g => g.ToDto()).ToList(),
            changedGarments.Where(g => g.IsDeleted).Select(g => g.Id).ToList(),
            changedOutfits.Where(o => !o.IsDeleted).Select(o => o.ToDto()).ToList(),
            changedOutfits.Where(o => o.IsDeleted).Select(o => o.Id).ToList(),
            changedWearLogs.Where(w => !w.IsDeleted).Select(w => new WearLogDto(
                w.Id, w.OutfitId, w.GarmentId, w.Outfit?.Name, w.Garment?.Name,
                w.Garment?.ThumbnailUrl ?? w.Garment?.ImageUrl, w.WornDate, w.Notes,
                w.WeatherTempC, w.WeatherCondition, w.CreatedAtUtc)).ToList(),
            changedWearLogs.Where(w => w.IsDeleted).Select(w => w.Id).ToList(),
            applied);
    }
}
