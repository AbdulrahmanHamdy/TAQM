using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Storage;

public class LocalFileStorageService : IImageStorageService
{
    private readonly string _rootPath;
    private readonly string _publicBaseUrl;

    public LocalFileStorageService(IConfiguration configuration, IHostEnvironment env)
    {
        var configuredPath = configuration["Storage:LocalBasePath"] ?? "wwwroot/uploads";
        _rootPath = Path.IsPathRooted(configuredPath)
            ? Path.GetFullPath(configuredPath)
            : Path.GetFullPath(Path.Combine(env.ContentRootPath, configuredPath));

        _publicBaseUrl = (configuration["Storage:PublicBaseUrl"] ?? "/uploads").TrimEnd('/');
        Directory.CreateDirectory(_rootPath);
    }

    public async Task<string> UploadAsync(string objectKey, byte[] content, string contentType, CancellationToken cancellationToken = default)
    {
        var cleanKey = objectKey.Replace('\\', '/').TrimStart('/');
        var fullPath = Path.GetFullPath(Path.Combine(_rootPath, cleanKey));
        if (!fullPath.StartsWith(_rootPath, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Invalid storage object key.");

        var dir = Path.GetDirectoryName(fullPath);
        if (!string.IsNullOrEmpty(dir))
            Directory.CreateDirectory(dir);

        await File.WriteAllBytesAsync(fullPath, content, cancellationToken);
        return $"{_publicBaseUrl}/{cleanKey}";
    }

    public Task DeleteAsync(string publicUrl, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(publicUrl))
            return Task.CompletedTask;

        var prefix = _publicBaseUrl + "/";
        string relative;
        if (publicUrl.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
            relative = publicUrl[prefix.Length..];
        else if (Uri.TryCreate(publicUrl, UriKind.Absolute, out var uri) && uri.AbsolutePath.Contains("/uploads/", StringComparison.OrdinalIgnoreCase))
            relative = uri.AbsolutePath.Split("/uploads/", 2, StringSplitOptions.None)[1];
        else
            return Task.CompletedTask;

        var fullPath = Path.GetFullPath(Path.Combine(_rootPath, relative.TrimStart('/')));
        if (fullPath.StartsWith(_rootPath, StringComparison.OrdinalIgnoreCase) && File.Exists(fullPath))
            File.Delete(fullPath);

        return Task.CompletedTask;
    }

    public Task DeleteUserFolderAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var userDir = Path.GetFullPath(Path.Combine(_rootPath, "users", userId.ToString("N")));
        if (userDir.StartsWith(_rootPath, StringComparison.OrdinalIgnoreCase) && Directory.Exists(userDir))
            Directory.Delete(userDir, recursive: true);

        return Task.CompletedTask;
    }
}
