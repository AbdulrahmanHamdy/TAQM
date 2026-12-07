using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;

namespace Taqm.Application.Services;

public class AiQuotaService : IAiQuotaService
{
    private readonly ITaqmDbContext _db;
    private readonly int _defaultDailyQuota;

    public AiQuotaService(ITaqmDbContext db, IConfiguration configuration)
    {
        _db = db;
        _defaultDailyQuota = int.TryParse(configuration["Gemini:DailyQuotaPerUser"], out var q) && q > 0 ? q : 120;
    }

    public async Task<(int Limit, int Used)> GetUsageTodayAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var userOverride = await _db.Users
            .Where(u => u.Id == userId)
            .Select(u => u.DailyAiQuotaOverride)
            .FirstOrDefaultAsync(cancellationToken);

        var limit = userOverride is > 0 ? userOverride.Value : _defaultDailyQuota;

        var used = await _db.AiUsages
            .Where(a => a.UserId == userId && a.UsageDate == today)
            .SumAsync(a => (int?)a.RequestCount, cancellationToken) ?? 0;

        return (limit, used);
    }

    public async Task<int> EnsureAndConsumeQuotaAsync(Guid userId, AiOperationType operationType, CancellationToken cancellationToken = default)
    {
        var (limit, used) = await GetUsageTodayAsync(userId, cancellationToken);
        if (used >= limit)
        {
            throw new QuotaExceededException(
                $"Daily AI limit ({limit} requests) reached. Please try again tomorrow.");
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var usage = await _db.AiUsages
            .FirstOrDefaultAsync(
                a => a.UserId == userId && a.UsageDate == today && a.OperationType == operationType,
                cancellationToken);

        if (usage is null)
        {
            usage = new AiUsage
            {
                UserId = userId,
                UsageDate = today,
                OperationType = operationType,
                RequestCount = 1,
                UpdatedAtUtc = DateTime.UtcNow
            };
            _db.AiUsages.Add(usage);
        }
        else
        {
            usage.RequestCount += 1;
            usage.UpdatedAtUtc = DateTime.UtcNow;
        }

        await _db.SaveChangesAsync(cancellationToken);
        return Math.Max(0, limit - (used + 1));
    }
}
