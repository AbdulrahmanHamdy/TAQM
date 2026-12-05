namespace Taqm.Application.DTOs;

public record RegisterRequest(
    string Email,
    string Password,
    string DisplayName,
    string PreferredLanguage = "ar");

public record LoginRequest(
    string Email,
    string Password);

public record GoogleAuthRequest(
    string IdToken,
    string PreferredLanguage = "ar");

public record RefreshTokenRequest(
    string RefreshToken);

public record UpdateProfileRequest(
    string? DisplayName,
    string? PreferredLanguage,
    string? City,
    double? Latitude,
    double? Longitude);

public record UserProfileDto(
    Guid Id,
    string Email,
    string DisplayName,
    string PreferredLanguage,
    string City,
    double Latitude,
    double Longitude,
    int DailyAiQuotaLimit,
    int DailyAiCallsUsed);

public record AuthResponse(
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAtUtc,
    UserProfileDto User);
