using System.Security.Cryptography;
using SkiaSharp;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Images;

public class ImageProcessor : IImageProcessor
{
    public async Task<ProcessedImageResult> ValidateAndStripExifAsync(
        Stream inputStream,
        int maxBytes = 8 * 1024 * 1024,
        bool preserveTransparency = false,
        CancellationToken cancellationToken = default)
    {
        using var buffer = new MemoryStream();
        var chunk = new byte[81920];
        int totalRead = 0;
        int read;
        while ((read = await inputStream.ReadAsync(chunk, cancellationToken)) > 0)
        {
            totalRead += read;
            if (totalRead > maxBytes)
                throw new TaqmException($"Image exceeds the maximum allowed size of {maxBytes / (1024 * 1024)} MB.", 413, "image_too_large");
            await buffer.WriteAsync(chunk.AsMemory(0, read), cancellationToken);
        }

        if (buffer.Length == 0)
            throw new TaqmException("Uploaded image is empty.", 400, "empty_image");

        var rawBytes = buffer.ToArray();
        using var data = SKData.CreateCopy(rawBytes);
        using var codec = SKCodec.Create(data)
            ?? throw new TaqmException("Unsupported or corrupted image file.", 400, "invalid_image");

        var info = codec.Info;
        if (info.Width < 32 || info.Height < 32)
            throw new TaqmException("Image resolution is too small (minimum 32x32).", 400, "image_too_small");

        using var decoded = SKBitmap.Decode(codec)
            ?? throw new TaqmException("Failed to decode uploaded image.", 400, "invalid_image");

        using var oriented = ApplyExifOrientation(decoded, codec.EncodedOrigin);

        var keepAlphaPng = preserveTransparency || HasMeaningfulAlpha(oriented);
        // Encoding from raw pixel bitmap strips all EXIF, GPS, XMP, and IPTC metadata.
        // Transparent background-removed garments are saved as lossless PNG to preserve alpha reliably.
        var cleanBytes = EncodeResized(oriented, maxSide: 1200, asPng: keepAlphaPng, webpQuality: 85);
        var thumbBytes = EncodeResized(oriented, maxSide: 360, asPng: keepAlphaPng, webpQuality: 80);
        var shaHex = Convert.ToHexString(SHA256.HashData(cleanBytes)).ToLowerInvariant();

        return keepAlphaPng
            ? new ProcessedImageResult(cleanBytes, thumbBytes, "image/png", "png", shaHex)
            : new ProcessedImageResult(cleanBytes, thumbBytes, "image/webp", "webp", shaHex);
    }

    private static bool HasMeaningfulAlpha(SKBitmap bitmap)
    {
        if (bitmap.AlphaType == SKAlphaType.Opaque)
            return false;

        // Sample grid pixels quickly to check if any pixel has alpha < 250.
        var stepX = Math.Max(1, bitmap.Width / 24);
        var stepY = Math.Max(1, bitmap.Height / 24);
        for (var y = 0; y < bitmap.Height; y += stepY)
        {
            for (var x = 0; x < bitmap.Width; x += stepX)
            {
                if (bitmap.GetPixel(x, y).Alpha < 250)
                    return true;
            }
        }
        return false;
    }

    private static byte[] EncodeResized(SKBitmap source, int maxSide, bool asPng, int webpQuality)
    {
        var scale = Math.Min(1.0, (double)maxSide / Math.Max(source.Width, source.Height));
        var targetW = Math.Max(1, (int)Math.Round(source.Width * scale));
        var targetH = Math.Max(1, (int)Math.Round(source.Height * scale));

        SKBitmap target = source;
        SKBitmap? resized = null;
        if (targetW != source.Width || targetH != source.Height)
        {
            var destInfo = new SKImageInfo(targetW, targetH, SKColorType.Rgba8888, source.AlphaType);
            resized = source.Resize(destInfo, SKSamplingOptions.Default);
            if (resized is not null)
                target = resized;
        }

        try
        {
            using var image = SKImage.FromBitmap(target);
            using var encoded = asPng
                ? image.Encode(SKEncodedImageFormat.Png, 100)
                : image.Encode(SKEncodedImageFormat.Webp, webpQuality);
            return encoded.ToArray();
        }
        finally
        {
            resized?.Dispose();
        }
    }

    private static SKBitmap ApplyExifOrientation(SKBitmap bitmap, SKEncodedOrigin origin)
    {
        if (origin is SKEncodedOrigin.TopLeft or SKEncodedOrigin.Default)
            return bitmap.Copy();

        var swap = origin is SKEncodedOrigin.LeftTop or SKEncodedOrigin.RightTop
            or SKEncodedOrigin.RightBottom or SKEncodedOrigin.LeftBottom;

        var width = swap ? bitmap.Height : bitmap.Width;
        var height = swap ? bitmap.Width : bitmap.Height;
        var rotated = new SKBitmap(width, height, bitmap.ColorType, bitmap.AlphaType);

        using var canvas = new SKCanvas(rotated);
        switch (origin)
        {
            case SKEncodedOrigin.TopRight:
                canvas.Scale(-1, 1, width / 2f, height / 2f);
                break;
            case SKEncodedOrigin.BottomRight:
                canvas.RotateDegrees(180, width / 2f, height / 2f);
                break;
            case SKEncodedOrigin.BottomLeft:
                canvas.Scale(1, -1, width / 2f, height / 2f);
                break;
            case SKEncodedOrigin.LeftTop:
                canvas.Translate(width, 0);
                canvas.RotateDegrees(90);
                canvas.Scale(1, -1, bitmap.Width / 2f, bitmap.Height / 2f);
                break;
            case SKEncodedOrigin.RightTop:
                canvas.Translate(width, 0);
                canvas.RotateDegrees(90);
                break;
            case SKEncodedOrigin.RightBottom:
                canvas.Translate(0, height);
                canvas.RotateDegrees(270);
                canvas.Scale(1, -1, bitmap.Width / 2f, bitmap.Height / 2f);
                break;
            case SKEncodedOrigin.LeftBottom:
                canvas.Translate(0, height);
                canvas.RotateDegrees(270);
                break;
        }

        canvas.DrawBitmap(bitmap, 0, 0);
        canvas.Flush();
        return rotated;
    }
}
