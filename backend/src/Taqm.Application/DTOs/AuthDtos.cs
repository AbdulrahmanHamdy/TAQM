namespace Taqm.Application.DTOs;

public record RegisterRequest(
    string Email,
    string Password,
    string DisplayName,
    string PreferredLanguage = "ar",
    string Gender = "Unspecified");

public record LoginRequest(
    string Email,
    string Password);

public record GoogleAuthRequest(
    string IdToken,
    string PreferredLanguage = "ar",
    string? Gender = null);

public record RefreshTokenRequest(
    string RefreshToken);

public record UpdateProfileRequest(
    string? DisplayName,
    string? PreferredLanguage,
    string? City,
    double? Latitude,
    double? Longitude,
    string? Gender = null);

public record UserProfileDto(
    Guid Id,
    string Email,
    string DisplayName,
    string PreferredLanguage,
    string City,
    double Latitude,
    double Longitude,
    int DailyAiQuotaLimit,
    int DailyAiCallsUsed,
    string Gender = "Unspecified");

public record AuthResponse(
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAtUtc,
    UserProfileDto User);
