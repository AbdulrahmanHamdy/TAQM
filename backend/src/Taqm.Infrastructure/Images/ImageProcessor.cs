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

    public Task<ProcessedImageResult> KeyOutStudioBackgroundToPngAsync(
        byte[] studioImageBytes,
        CancellationToken cancellationToken = default)
    {
        using var data = SKData.CreateCopy(studioImageBytes);
        using var decoded = SKBitmap.Decode(data)
            ?? throw new TaqmException("Failed to decode studio garment image.", 400, "invalid_image");

        var w = decoded.Width;
        var h = decoded.Height;
        using var rgba = new SKBitmap(w, h, SKColorType.Rgba8888, SKAlphaType.Unpremul);
        using (var c = new SKCanvas(rgba))
        {
            c.DrawBitmap(decoded, 0, 0);
        }

        // Edge flood-fill from image borders: strips connected near-white studio background
        // without touching white/cream fabric pixels enclosed inside the garment silhouette.
        var visited = new bool[w * h];
        var bgMask = new bool[w * h];
        var queue = new Queue<(int X, int Y)>();

        bool IsNearWhite(SKColor col) =>
            col.Alpha < 30 || (col.Red >= 232 && col.Green >= 232 && col.Blue >= 232);

        void TrySeed(int sx, int sy)
        {
            var idx = sy * w + sx;
            if (visited[idx]) return;
            if (IsNearWhite(rgba.GetPixel(sx, sy)))
            {
                visited[idx] = true;
                bgMask[idx] = true;
                queue.Enqueue((sx, sy));
            }
        }

        for (var x = 0; x < w; x++) { TrySeed(x, 0); TrySeed(x, h - 1); }
        for (var y = 0; y < h; y++) { TrySeed(0, y); TrySeed(w - 1, y); }

        ReadOnlySpan<(int Dx, int Dy)> dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];
        while (queue.Count > 0)
        {
            var (cx, cy) = queue.Dequeue();
            foreach (var (dx, dy) in dirs)
            {
                var nx = cx + dx;
                var ny = cy + dy;
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                var nIdx = ny * w + nx;
                if (visited[nIdx]) continue;
                visited[nIdx] = true;
                if (IsNearWhite(rgba.GetPixel(nx, ny)))
                {
                    bgMask[nIdx] = true;
                    queue.Enqueue((nx, ny));
                }
            }
        }

        var minX = w;
        var minY = h;
        var maxX = -1;
        var maxY = -1;

        for (var y = 0; y < h; y++)
        {
            for (var x = 0; x < w; x++)
            {
                var idx = y * w + x;
                if (bgMask[idx])
                {
                    rgba.SetPixel(x, y, new SKColor(0, 0, 0, 0));
                }
                else
                {
                    if (x < minX) minX = x;
                    if (x > maxX) maxX = x;
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }

        SKBitmap finalBmp = rgba;
        SKBitmap? cropped = null;
        if (maxX > minX && maxY > minY)
        {
            const int pad = 8;
            var rx = Math.Max(0, minX - pad);
            var ry = Math.Max(0, minY - pad);
            var rw = Math.Min(w - rx, (maxX - minX) + 1 + pad * 2);
            var rh = Math.Min(h - ry, (maxY - minY) + 1 + pad * 2);
            cropped = new SKBitmap(rw, rh, SKColorType.Rgba8888, SKAlphaType.Unpremul);
            if (rgba.ExtractSubset(cropped, new SKRectI(rx, ry, rx + rw, ry + rh)))
                finalBmp = cropped;
        }

        try
        {
            var cleanBytes = EncodeResized(finalBmp, maxSide: 1200, asPng: true, webpQuality: 100);
            var thumbBytes = EncodeResized(finalBmp, maxSide: 360, asPng: true, webpQuality: 100);
            var shaHex = Convert.ToHexString(SHA256.HashData(cleanBytes)).ToLowerInvariant();
            return Task.FromResult(new ProcessedImageResult(cleanBytes, thumbBytes, "image/png", "png", shaHex));
        }
        finally
        {
            cropped?.Dispose();
        }
    }

    public Task<ProcessedImageResult> CropToNormalizedBoxAsync(
        byte[] imageBytes,
        int yMin,
        int xMin,
        int yMax,
        int xMax,
        bool preserveTransparency = false,
        CancellationToken cancellationToken = default)
    {
        using var data = SKData.CreateCopy(imageBytes);
        using var codec = SKCodec.Create(data)
            ?? throw new TaqmException("Unsupported image file.", 400, "invalid_image");
        using var decoded = SKBitmap.Decode(codec)
            ?? throw new TaqmException("Failed to decode image.", 400, "invalid_image");
        using var oriented = ApplyExifOrientation(decoded, codec.EncodedOrigin);

        var left = Math.Clamp((int)Math.Floor((xMin / 1000.0) * oriented.Width), 0, oriented.Width - 1);
        var top = Math.Clamp((int)Math.Floor((yMin / 1000.0) * oriented.Height), 0, oriented.Height - 1);
        var right = Math.Clamp((int)Math.Ceiling((xMax / 1000.0) * oriented.Width), left + 1, oriented.Width);
        var bottom = Math.Clamp((int)Math.Ceiling((yMax / 1000.0) * oriented.Height), top + 1, oriented.Height);

        var cw = Math.Max(32, right - left);
        var ch = Math.Max(32, bottom - top);
        using var subset = new SKBitmap(cw, ch, SKColorType.Rgba8888, oriented.AlphaType);
        SKBitmap target = oriented.ExtractSubset(subset, new SKRectI(left, top, Math.Min(oriented.Width, left + cw), Math.Min(oriented.Height, top + ch)))
            ? subset
            : oriented;

        var keepPng = preserveTransparency || HasMeaningfulAlpha(target);
        var cleanBytes = EncodeResized(target, maxSide: 1200, asPng: keepPng, webpQuality: 85);
        var thumbBytes = EncodeResized(target, maxSide: 360, asPng: keepPng, webpQuality: 80);
        var shaHex = Convert.ToHexString(SHA256.HashData(cleanBytes)).ToLowerInvariant();

        return Task.FromResult(keepPng
            ? new ProcessedImageResult(cleanBytes, thumbBytes, "image/png", "png", shaHex)
            : new ProcessedImageResult(cleanBytes, thumbBytes, "image/webp", "webp", shaHex));
    }
}
