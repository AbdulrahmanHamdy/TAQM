using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using FluentAssertions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Moq;
using Taqm.Application.DTOs;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;
using Taqm.Infrastructure.Persistence;

namespace Taqm.IntegrationTests;

public class TaqmWebApplicationFactory : WebApplicationFactory<Program>
{
    private readonly string _dbName = $"TaqmIntegration_{Guid.NewGuid():N}";
    public Mock<IGeminiService> GeminiMock { get; } = new();

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing");
        builder.ConfigureServices(services =>
        {
            services.RemoveAll<DbContextOptions<TaqmDbContext>>();
            services.RemoveAll<TaqmDbContext>();
            services.AddDbContext<TaqmDbContext>(opts => opts.UseInMemoryDatabase(_dbName));

            services.RemoveAll<IGeminiService>();
            services.AddSingleton(GeminiMock.Object);
        });
    }
}

public class AuthAndGarmentEndpointTests : IClassFixture<TaqmWebApplicationFactory>
{
    private readonly TaqmWebApplicationFactory _factory;

    public AuthAndGarmentEndpointTests(TaqmWebApplicationFactory factory)
    {
        _factory = factory;
    }

    private async Task<(HttpClient Client, AuthResponse Auth)> CreateAuthenticatedClientAsync(string emailPrefix)
    {
        var client = _factory.CreateClient();
        var reg = new RegisterRequest($"{emailPrefix}_{Guid.NewGuid():N}@taqm.app", "TaqmPass123!", "Abdulrahman", "ar");
        var resp = await client.PostAsJsonAsync("/api/v1/auth/register", reg);
        resp.StatusCode.Should().Be(HttpStatusCode.Created);

        var auth = await resp.Content.ReadFromJsonAsync<AuthResponse>();
        auth.Should().NotBeNull();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", auth!.AccessToken);
        return (client, auth);
    }

    [Fact]
    public async Task RegisterLoginRefreshAndDeleteAccount_FullLifecycleWorks()
    {
        var client = _factory.CreateClient();
        var email = $"user_{Guid.NewGuid():N}@taqm.app";
        var registerResp = await client.PostAsJsonAsync("/api/v1/auth/register",
            new RegisterRequest(email, "SecretPass99!", "Nour", "ar"));
        registerResp.StatusCode.Should().Be(HttpStatusCode.Created);

        var loginResp = await client.PostAsJsonAsync("/api/v1/auth/login",
            new LoginRequest(email, "SecretPass99!"));
        loginResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var loginAuth = await loginResp.Content.ReadFromJsonAsync<AuthResponse>();
        loginAuth.Should().NotBeNull();

        var refreshResp = await client.PostAsJsonAsync("/api/v1/auth/refresh",
            new RefreshTokenRequest(loginAuth!.RefreshToken));
        refreshResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var refreshed = await refreshResp.Content.ReadFromJsonAsync<AuthResponse>();
        refreshed!.RefreshToken.Should().NotBe(loginAuth.RefreshToken);

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", refreshed.AccessToken);
        var meResp = await client.GetAsync("/api/v1/auth/me");
        meResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var deleteResp = await client.DeleteAsync("/api/v1/auth/account");
        deleteResp.StatusCode.Should().Be(HttpStatusCode.NoContent);

        var loginAfterDelete = await client.PostAsJsonAsync("/api/v1/auth/login",
            new LoginRequest(email, "SecretPass99!"));
        loginAfterDelete.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task GarmentsCrud_EnforcesStrictUserOwnership()
    {
        var (ownerClient, _) = await CreateAuthenticatedClientAsync("owner");
        var (otherClient, _) = await CreateAuthenticatedClientAsync("other");

        var createReq = new CreateGarmentRequest(
            null,
            "قميص كتان أخضر",
            GarmentCategory.Tops,
            "Linen Shirt",
            "Forest Green",
            "#163621",
            new List<string> { "Cream" },
            "Solid",
            new List<string> { "Spring", "Summer" },
            3,
            new List<string> { "Tailored", "Smart Casual" },
            "/uploads/shirt.webp",
            "/uploads/shirt_thumb.webp",
            null,
            850m,
            "EGP",
            "Local Atelier",
            null,
            true);

        var createResp = await ownerClient.PostAsJsonAsync("/api/v1/garments", createReq);
        createResp.StatusCode.Should().Be(HttpStatusCode.Created);
        var created = await createResp.Content.ReadFromJsonAsync<GarmentDto>();
        created.Should().NotBeNull();

        // Owner can list & update
        var listResp = await ownerClient.GetAsync("/api/v1/garments?category=Tops");
        listResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var listed = await listResp.Content.ReadFromJsonAsync<List<GarmentDto>>();
        listed!.Should().ContainSingle(g => g.Id == created!.Id);

        // Other user CANNOT access or delete owner's garment
        var otherGet = await otherClient.GetAsync($"/api/v1/garments/{created!.Id}");
        otherGet.StatusCode.Should().Be(HttpStatusCode.NotFound);

        var otherDelete = await otherClient.DeleteAsync($"/api/v1/garments/{created.Id}");
        otherDelete.StatusCode.Should().Be(HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task GenerateOutfits_RetriesOnceWhenFirstSuggestionInvalid()
    {
        var (client, _) = await CreateAuthenticatedClientAsync("stylist");

        var top = await (await client.PostAsJsonAsync("/api/v1/garments", new CreateGarmentRequest(
            null, "تيشيرت كريمي", GarmentCategory.Tops, "Tee", "Cream", "#F6F0E0", null, "Solid", null, 2, null, "/uploads/t.webp", null, null, 400m, "EGP", null, null)))
            .Content.ReadFromJsonAsync<GarmentDto>();

        var bottom = await (await client.PostAsJsonAsync("/api/v1/garments", new CreateGarmentRequest(
            null, "بنطلون زيتوني", GarmentCategory.Bottoms, "Chinos", "Olive", "#4E744C", null, "Solid", null, 3, null, "/uploads/b.webp", null, null, 950m, "EGP", null, null)))
            .Content.ReadFromJsonAsync<GarmentDto>();

        var shoes = await (await client.PostAsJsonAsync("/api/v1/garments", new CreateGarmentRequest(
            null, "سنيكرز أبيض", GarmentCategory.Shoes, "Sneakers", "White", "#FAF6EC", null, "Solid", null, 2, null, "/uploads/s.webp", null, null, 1500m, "EGP", null, null)))
            .Content.ReadFromJsonAsync<GarmentDto>();

        var callCount = 0;
        _factory.GeminiMock
            .Setup(g => g.GenerateOutfitsAsync(
                It.IsAny<IReadOnlyList<Garment>>(),
                It.IsAny<string>(),
                It.IsAny<string?>(),
                It.IsAny<double?>(),
                It.IsAny<string?>(),
                It.IsAny<string>(),
                It.IsAny<string?>(),
                It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                callCount++;
                if (callCount == 1)
                {
                    // Missing shoes on first attempt -> triggers single retry
                    return new List<RawOutfitSuggestion>
                    {
                        new("Invalid First", new List<Guid> { top!.Id, bottom!.Id }, "Missing shoes")
                    };
                }
                return new List<RawOutfitSuggestion>
                {
                    new("طقم مشوار العصر", new List<Guid> { top!.Id, bottom!.Id, shoes!.Id }, "مريح ومتناسق")
                };
            });

        var genResp = await client.PostAsJsonAsync("/api/v1/outfits/generate",
            new GenerateOutfitsRequest("خروجة مع الصحاب", "مشمس", 26, null, "ar"));

        genResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var result = await genResp.Content.ReadFromJsonAsync<GenerateOutfitsResponse>();
        result!.Outfits.Should().ContainSingle(o => o.Name == "طقم مشوار العصر");
        callCount.Should().Be(2);
    }

    [Fact]
    public async Task HealthEndpoint_ReturnsHealthy()
    {
        var client = _factory.CreateClient();
        var resp = await client.GetAsync("/health");
        resp.StatusCode.Should().Be(HttpStatusCode.OK);
    }
}
