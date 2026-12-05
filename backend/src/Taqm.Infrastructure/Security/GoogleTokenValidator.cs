using Google.Apis.Auth;
using Microsoft.Extensions.Configuration;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;

namespace Taqm.Infrastructure.Security;

public class GoogleTokenValidator : IGoogleTokenValidator
{
    private readonly string? _clientId;

    public GoogleTokenValidator(IConfiguration configuration)
    {
        _clientId = configuration["GoogleAuth:ClientId"];
    }

    public async Task<GoogleUserPayload> ValidateIdTokenAsync(string idToken, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_clientId) || _clientId.StartsWith("YOUR_", StringComparison.OrdinalIgnoreCase))
        {
            throw new ExternalServiceException("Google authentication is not configured on this server.", 503);
        }

        try
        {
            var settings = new GoogleJsonWebSignature.ValidationSettings
            {
                Audience = new[] { _clientId }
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
