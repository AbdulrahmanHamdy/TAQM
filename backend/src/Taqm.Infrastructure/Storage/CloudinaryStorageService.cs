using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Storage;

public class CloudinaryStorageService : IImageStorageService
{
    private readonly HttpClient _http;
    private readonly string _cloudName;
    private readonly string _apiKey;
    private readonly string _apiSecret;

    public CloudinaryStorageService(HttpClient http, IConfiguration configuration)
    {
        _http = http;
        _cloudName = configuration["Storage:Cloudinary:CloudName"] ?? throw new InvalidOperationException("Storage:Cloudinary:CloudName is required.");
        _apiKey = configuration["Storage:Cloudinary:ApiKey"] ?? throw new InvalidOperationException("Storage:Cloudinary:ApiKey is required.");
        _apiSecret = configuration["Storage:Cloudinary:ApiSecret"] ?? throw new InvalidOperationException("Storage:Cloudinary:ApiSecret is required.");
    }

    public async Task<string> UploadAsync(string objectKey, byte[] content, string contentType, CancellationToken cancellationToken = default)
    {
        var publicId = Path.ChangeExtension(objectKey.TrimStart('/'), null)?.Replace('\\', '/') ?? Guid.NewGuid().ToString("N");
        var timestamp = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
        var signature = Sign($"public_id={publicId}&timestamp={timestamp}{_apiSecret}");

        using var form = new MultipartFormDataContent();
        form.Add(new ByteArrayContent(content), "file", Path.GetFileName(objectKey));
        form.Add(new StringContent(publicId), "public_id");
        form.Add(new StringContent(timestamp), "timestamp");
        form.Add(new StringContent(_apiKey), "api_key");
        form.Add(new StringContent(signature), "signature");

        var url = $"https://api.cloudinary.com/v1_1/{_cloudName}/image/upload";
        var resp = await _http.PostAsync(url, form, cancellationToken);
        if (!resp.IsSuccessStatusCode)
            throw new ExternalServiceException("Image upload to Cloudinary failed.", 502);

        var json = await resp.Content.ReadFromJsonAsync<JsonElement>(cancellationToken);
        return json.GetProperty("secure_url").GetString() ?? throw new ExternalServiceException("Missing secure_url from Cloudinary.", 502);
    }

    public async Task DeleteAsync(string publicUrl, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(publicUrl) || !Uri.TryCreate(publicUrl, UriKind.Absolute, out var uri))
            return;

        var segments = uri.AbsolutePath.Split("/upload/", 2, StringSplitOptions.None);
        if (segments.Length != 2) return;

        var afterUpload = segments[1];
        if (afterUpload.StartsWith("v", StringComparison.OrdinalIgnoreCase) && afterUpload.Contains('/'))
            afterUpload = afterUpload[(afterUpload.IndexOf('/') + 1)..];
        var publicId = Path.ChangeExtension(afterUpload, null) ?? afterUpload;

        var timestamp = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
        var signature = Sign($"public_id={publicId}&timestamp={timestamp}{_apiSecret}");

        using var form = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["public_id"] = publicId,
            ["timestamp"] = timestamp,
            ["api_key"] = _apiKey,
            ["signature"] = signature
        });

        await _http.PostAsync($"https://api.cloudinary.com/v1_1/{_cloudName}/image/destroy", form, cancellationToken);
    }

    public Task DeleteUserFolderAsync(Guid userId, CancellationToken cancellationToken = default) => Task.CompletedTask;

    private static string Sign(string raw)
    {
        var bytes = SHA1.HashData(Encoding.UTF8.GetBytes(raw));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }
}
