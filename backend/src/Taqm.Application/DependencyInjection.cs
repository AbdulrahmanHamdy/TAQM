using FluentValidation;
using Microsoft.Extensions.DependencyInjection;
using Taqm.Application.Interfaces;
using Taqm.Application.Services;

namespace Taqm.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddValidatorsFromAssembly(typeof(DependencyInjection).Assembly);

        services.AddScoped<IAiQuotaService, AiQuotaService>();
        services.AddScoped<IOutfitSuggestionValidator, OutfitSuggestionValidator>();
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IGarmentService, GarmentService>();
        services.AddScoped<IOutfitService, OutfitService>();
        services.AddScoped<IWearLogService, WearLogService>();
        services.AddScoped<IStatsService, StatsService>();
        services.AddScoped<ISyncService, SyncService>();
        services.AddScoped<IFitCheckService, FitCheckService>();

        return services;
    }
}
