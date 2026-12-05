using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Taqm.Application.Interfaces;
using Taqm.Infrastructure.AI;
using Taqm.Infrastructure.Images;
using Taqm.Infrastructure.Persistence;
using Taqm.Infrastructure.Security;
using Taqm.Infrastructure.Storage;

namespace Taqm.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(
        this IServiceCollection services,
        IConfiguration configuration,
        bool skipDbRegistration = false)
    {
        if (!skipDbRegistration)
        {
            var connectionString = configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection must be configured.");

            services.AddDbContext<TaqmDbContext>(options =>
                options.UseSqlServer(connectionString, sql =>
                {
                    sql.EnableRetryOnFailure(maxRetryCount: 4, maxRetryDelay: TimeSpan.FromSeconds(10), errorNumbersToAdd: null);
                }));
        }

        services.AddScoped<ITaqmDbContext>(sp => sp.GetRequiredService<TaqmDbContext>());

        services.AddScoped<IJwtTokenService, JwtTokenService>();
        services.AddScoped<IPasswordHasher, BcryptPasswordHasher>();
        services.AddScoped<IGoogleTokenValidator, GoogleTokenValidator>();
        services.AddScoped<IImageProcessor, ImageProcessor>();

        services.AddHttpClient<IGeminiService, GeminiService>(client =>
        {
            client.Timeout = TimeSpan.FromSeconds(45);
        });

        var storageProvider = (configuration["Storage:Provider"] ?? "Local").Trim().ToLowerInvariant();
        switch (storageProvider)
        {
            case "cloudflarer2":
            case "r2":
                services.AddSingleton<IImageStorageService, CloudflareR2StorageService>();
                break;
            case "cloudinary":
                services.AddHttpClient<IImageStorageService, CloudinaryStorageService>();
                break;
            default:
                services.AddSingleton<IImageStorageService, LocalFileStorageService>();
                break;
        }

        return services;
    }
}
