using Amazon.Runtime;
using Amazon.S3;
using Amazon.S3.Model;
using Microsoft.Extensions.Configuration;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Storage;

public class CloudflareR2StorageService : IImageStorageService, IDisposable
{
    private readonly IAmazonS3 _s3;
    private readonly string _bucket;
    private readonly string _publicDomain;

    public CloudflareR2StorageService(IConfiguration configuration)
    {
        var accountId = configuration["Storage:R2:AccountId"] ?? throw new InvalidOperationException("Storage:R2:AccountId is required.");
        var accessKey = configuration["Storage:R2:AccessKeyId"] ?? throw new InvalidOperationException("Storage:R2:AccessKeyId is required.");
        var secretKey = configuration["Storage:R2:SecretAccessKey"] ?? throw new InvalidOperationException("Storage:R2:SecretAccessKey is required.");
        _bucket = configuration["Storage:R2:BucketName"] ?? "taqm-garments";
        _publicDomain = (configuration["Storage:R2:PublicDomain"] ?? $"https://{_bucket}.{accountId}.r2.dev").TrimEnd('/');

        var credentials = new BasicAWSCredentials(accessKey, secretKey);
        var s3Config = new AmazonS3Config
        {
            ServiceURL = $"https://{accountId}.r2.cloudflarestorage.com",
            ForcePathStyle = true
        };
        _s3 = new AmazonS3Client(credentials, s3Config);
    }

    public async Task<string> UploadAsync(string objectKey, byte[] content, string contentType, CancellationToken cancellationToken = default)
    {
        var cleanKey = objectKey.TrimStart('/');
        using var ms = new MemoryStream(content);
        var request = new PutObjectRequest
        {
            BucketName = _bucket,
            Key = cleanKey,
            InputStream = ms,
            ContentType = contentType,
            DisablePayloadSigning = true
        };

        await _s3.PutObjectAsync(request, cancellationToken);
        return $"{_publicDomain}/{cleanKey}";
    }

    public async Task DeleteAsync(string publicUrl, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(publicUrl)) return;
        var prefix = _publicDomain + "/";
        if (!publicUrl.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) return;

        var key = publicUrl[prefix.Length..];
        await _s3.DeleteObjectAsync(_bucket, key, cancellationToken);
    }

    public async Task DeleteUserFolderAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var prefix = $"users/{userId:N}/";
        var list = await _s3.ListObjectsV2Async(new ListObjectsV2Request
        {
            BucketName = _bucket,
            Prefix = prefix
        }, cancellationToken);

        if (list.S3Objects.Count == 0) return;

        await _s3.DeleteObjectsAsync(new DeleteObjectsRequest
        {
            BucketName = _bucket,
            Objects = list.S3Objects.Select(o => new KeyVersion { Key = o.Key }).ToList()
        }, cancellationToken);
    }

    public void Dispose() => _s3.Dispose();
}
