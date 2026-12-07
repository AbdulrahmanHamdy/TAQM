using Google.Apis.Auth;
using Microsoft.Extensions.Configuration;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Security;

public class GoogleTokenValidator : IGoogleTokenValidator
{
    private readonly string[] _clientIds;

    public GoogleTokenValidator(IConfiguration configuration)
    {
        var raw = configuration["GoogleAuth:ClientId"];
        if (string.IsNullOrWhiteSpace(raw) || raw.StartsWith("YOUR_", StringComparison.OrdinalIgnoreCase))
        {
            _clientIds = Array.Empty<string>();
        }
        else
        {
            _clientIds = raw
                .Split(new[] { ',', ';' }, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                .ToArray();
        }
    }

    public async Task<GoogleUserPayload> ValidateIdTokenAsync(string idToken, CancellationToken cancellationToken = default)
    {
        if (_clientIds.Length == 0)
        {
            throw new ExternalServiceException("Google authentication is not configured on this server.", 503);
        }

        try
        {
            var settings = new GoogleJsonWebSignature.ValidationSettings
            {
                Audience = _clientIds
            };

            var payload = await GoogleJsonWebSignature.ValidateAsync(idToken, settings);
            return new GoogleUserPayload(payload.Subject, payload.Email, payload.Name ?? payload.Email);
        }
        catch (InvalidJwtException ex)
        {
            throw new UnauthorizedException($"Invalid Google ID token: {ex.Message}");
        }
    }
}
