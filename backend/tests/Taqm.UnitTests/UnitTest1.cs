using FluentAssertions;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using SkiaSharp;
using Taqm.Application.Interfaces;
using Taqm.Application.Services;
using Taqm.Domain.Entities;
using Taqm.Domain.Enums;
using Taqm.Infrastructure.Images;
using Taqm.Infrastructure.Persistence;

namespace Taqm.UnitTests;

public class OutfitSuggestionValidatorTests
{
    private readonly OutfitSuggestionValidator _sut = new();

    private static Garment MakeGarment(Guid id, GarmentCategory category, string name = "Item") => new()
    {
        Id = id,
        UserId = Guid.NewGuid(),
        Name = name,
        Category = category,
        SubType = category.ToString(),
        PrimaryColor = "Forest Green",
        PrimaryColorHex = "#163621",
        Pattern = "Solid",
        ImageUrl = "/uploads/item.webp"
    };

    [Fact]
    public void Validate_AcceptsTopBottomAndShoesOwnedByUser()
    {
        var top = MakeGarment(Guid.NewGuid(), GarmentCategory.Tops, "Linen Shirt");
        var bottom = MakeGarment(Guid.NewGuid(), GarmentCategory.Bottoms, "Olive Chinos");
        var shoes = MakeGarment(Guid.NewGuid(), GarmentCategory.Shoes, "Loafers");
        var closet = new Dictionary<Guid, Garment>
        {
            [top.Id] = top,
            [bottom.Id] = bottom,
            [shoes.Id] = shoes
        };

        var suggestions = new List<RawOutfitSuggestion>
        {
            new("طقم كاجوال", new List<Guid> { top.Id, bottom.Id, shoes.Id }, "ألوان متناسقة للنهار")
        };

        var result = _sut.Validate(suggestions, closet);

        result.IsValid.Should().BeTrue();
        result.Errors.Should().BeEmpty();
        result.ValidOutfits.Should().HaveCount(1);
        result.ValidOutfits[0].Items.Should().HaveCount(3);
    }

    [Fact]
    public void Validate_AcceptsOnePiecePlusShoes()
    {
        var dress = MakeGarment(Guid.NewGuid(), GarmentCategory.OnePiece, "Summer Dress");
        var shoes = MakeGarment(Guid.NewGuid(), GarmentCategory.Shoes, "Sandals");
        var closet = new Dictionary<Guid, Garment>
        {
            [dress.Id] = dress,
            [shoes.Id] = shoes
        };

        var suggestions = new List<RawOutfitSuggestion>
        {
            new("إطلالة صيفية", new List<Guid> { dress.Id, shoes.Id }, "مناسب للجو الدافي")
        };

        var result = _sut.Validate(suggestions, closet);

        result.IsValid.Should().BeTrue();
        result.ValidOutfits.Should().HaveCount(1);
    }

    [Fact]
    public void Validate_RejectsUnknownOrOtherUsersGarmentIds()
    {
        var top = MakeGarment(Guid.NewGuid(), GarmentCategory.Tops);
        var bottom = MakeGarment(Guid.NewGuid(), GarmentCategory.Bottoms);
        var shoes = MakeGarment(Guid.NewGuid(), GarmentCategory.Shoes);
        var foreignId = Guid.NewGuid();

        var closet = new Dictionary<Guid, Garment>
        {
            [top.Id] = top,
            [bottom.Id] = bottom,
            [shoes.Id] = shoes
        };

        var suggestions = new List<RawOutfitSuggestion>
        {
            new("Bad Outfit", new List<Guid> { top.Id, bottom.Id, shoes.Id, foreignId }, "Injected ID")
        };

        var result = _sut.Validate(suggestions, closet);

        result.IsValid.Should().BeFalse();
        result.ValidOutfits.Should().BeEmpty();
        result.Errors.Should().ContainSingle(e => e.Contains(foreignId.ToString()));
    }

    [Fact]
    public void Validate_RejectsOutfitMissingShoes()
    {
        var top = MakeGarment(Guid.NewGuid(), GarmentCategory.Tops);
        var bottom = MakeGarment(Guid.NewGuid(), GarmentCategory.Bottoms);
        var closet = new Dictionary<Guid, Garment>
        {
            [top.Id] = top,
            [bottom.Id] = bottom
        };

        var suggestions = new List<RawOutfitSuggestion>
        {
            new("No Shoes", new List<Guid> { top.Id, bottom.Id }, "Incomplete")
        };

        var result = _sut.Validate(suggestions, closet);

        result.IsValid.Should().BeFalse();
        result.Errors.Should().ContainSingle(e => e.Contains("Shoes"));
    }

    [Fact]
    public void Validate_RejectsOutfitMissingBottomWhenNoOnePiece()
    {
        var top = MakeGarment(Guid.NewGuid(), GarmentCategory.Tops);
        var shoes = MakeGarment(Guid.NewGuid(), GarmentCategory.Shoes);
        var closet = new Dictionary<Guid, Garment>
        {
            [top.Id] = top,
            [shoes.Id] = shoes
        };

        var suggestions = new List<RawOutfitSuggestion>
        {
            new("Missing Bottom", new List<Guid> { top.Id, shoes.Id }, "Incomplete")
        };

        var result = _sut.Validate(suggestions, closet);

        result.IsValid.Should().BeFalse();
        result.Errors.Should().ContainSingle(e => e.Contains("Bottom"));
    }
}

public class AiQuotaServiceTests
{
    private static TaqmDbContext CreateDb()
    {
        var opts = new DbContextOptionsBuilder<TaqmDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TaqmDbContext(opts);
    }

    [Fact]
    public async Task EnsureAndConsumeQuota_EnforcesConfiguredDailyLimit()
    {
        await using var db = CreateDb();
        var user = new User { Email = "quota@taqm.app", DisplayName = "Quota User" };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["Gemini:DailyQuotaPerUser"] = "2" })
            .Build();

        var sut = new AiQuotaService(db, config);

        var rem1 = await sut.EnsureAndConsumeQuotaAsync(user.Id, AiOperationType.AnalyzeGarment);
        var rem2 = await sut.EnsureAndConsumeQuotaAsync(user.Id, AiOperationType.GenerateOutfits);

        rem1.Should().Be(1);
        rem2.Should().Be(0);

        var act = async () => await sut.EnsureAndConsumeQuotaAsync(user.Id, AiOperationType.GenerateOutfits);
        await act.Should().ThrowAsync<Taqm.Application.Exceptions.QuotaExceededException>();
    }

    [Fact]
    public async Task EnsureAndConsumeQuota_RespectsPerUserOverride()
    {
        await using var db = CreateDb();
        var user = new User { Email = "vip@taqm.app", DisplayName = "VIP", DailyAiQuotaOverride = 5 };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["Gemini:DailyQuotaPerUser"] = "1" })
            .Build();

        var sut = new AiQuotaService(db, config);

        var rem1 = await sut.EnsureAndConsumeQuotaAsync(user.Id, AiOperationType.GenerateOutfits);
        var rem2 = await sut.EnsureAndConsumeQuotaAsync(user.Id, AiOperationType.GenerateOutfits);

        rem1.Should().Be(4);
        rem2.Should().Be(3);
    }
}

public class ImageProcessorTests
{
    [Fact]
    public async Task ValidateAndStripExif_PreservesPngAlphaTransparencyForCutouts()
    {
        using var bmp = new SKBitmap(64, 64, SKColorType.Rgba8888, SKAlphaType.Unpremul);
        bmp.Erase(new SKColor(0, 0, 0, 0)); // transparent background
        for (var y = 16; y < 48; y++)
            for (var x = 16; x < 48; x++)
                bmp.SetPixel(x, y, new SKColor(137, 153, 172, 255)); // opaque center garment

        using var img = SKImage.FromBitmap(bmp);
        using var encoded = img.Encode(SKEncodedImageFormat.Png, 100);
        await using var ms = new MemoryStream(encoded.ToArray());

        var sut = new ImageProcessor();
        var result = await sut.ValidateAndStripExifAsync(ms, preserveTransparency: true);

        result.ContentType.Should().Be("image/png");
        result.FileExtension.Should().Be("png");

        using var outBmp = SKBitmap.Decode(result.CleanImageBytes);
        outBmp.GetPixel(2, 2).Alpha.Should().Be(0);
        outBmp.GetPixel(32, 32).Alpha.Should().Be(255);

        using var thumbBmp = SKBitmap.Decode(result.ThumbnailBytes);
        thumbBmp.GetPixel(2, 2).Alpha.Should().Be(0);
    }

    [Fact]
    public async Task KeyOutStudioBackgroundToPng_RemovesOuterWhiteWhilePreservingCreamInterior()
    {
        using var bmp = new SKBitmap(80, 80, SKColorType.Rgba8888, SKAlphaType.Unpremul);
        bmp.Erase(new SKColor(255, 255, 255, 255)); // Pure white studio background
        // Dark shirt border + near-white/cream interior sealed inside
        for (var y = 16; y < 64; y++)
        {
            for (var x = 16; x < 64; x++)
            {
                var isEdge = y is 16 or 63 || x is 16 or 63;
                bmp.SetPixel(x, y, isEdge
                    ? new SKColor(200, 192, 178, 255) // Cream hem edge
                    : new SKColor(246, 244, 240, 255)); // Very light cream center
            }
        }

        using var img = SKImage.FromBitmap(bmp);
        using var encoded = img.Encode(SKEncodedImageFormat.Png, 100);

        var sut = new ImageProcessor();
        var result = await sut.KeyOutStudioBackgroundToPngAsync(encoded.ToArray());

        result.ContentType.Should().Be("image/png");
        using var outBmp = SKBitmap.Decode(result.CleanImageBytes);
        outBmp.GetPixel(0, 0).Alpha.Should().Be(0); // Outer white removed cleanly
        outBmp.GetPixel(outBmp.Width / 2, outBmp.Height / 2).Alpha.Should().Be(255); // Interior garment stayed opaque!
    }
}
