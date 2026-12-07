using Microsoft.EntityFrameworkCore;
using Taqm.Application.DTOs;
using Taqm.Application.Exceptions;
using Taqm.Application.Interfaces;
using Taqm.Domain.Entities;

namespace Taqm.Application.Services;

public class AuthService : IAuthService
{
    private readonly ITaqmDbContext _db;
    private readonly IJwtTokenService _jwt;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IGoogleTokenValidator _googleValidator;
    private readonly IAiQuotaService _quotaService;
    private readonly IImageStorageService _storage;

    public AuthService(
        ITaqmDbContext db,
        IJwtTokenService jwt,
        IPasswordHasher passwordHasher,
        IGoogleTokenValidator googleValidator,
        IAiQuotaService quotaService,
        IImageStorageService storage)
    {
        _db = db;
        _jwt = jwt;
        _passwordHasher = passwordHasher;
        _googleValidator = googleValidator;
        _quotaService = quotaService;
        _storage = storage;
    }

    public async Task<AuthResponse> RegisterAsync(RegisterRequest request, CancellationToken cancellationToken = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var exists = await _db.Users.AnyAsync(u => u.Email == normalizedEmail, cancellationToken);
        if (exists)
            throw new ConflictException("An account with this email already exists.");

        var user = new User
        {
            Email = normalizedEmail,
            PasswordHash = _passwordHasher.HashPassword(request.Password),
            DisplayName = request.DisplayName.Trim(),
            PreferredLanguage = request.PreferredLanguage is "en" ? "en" : "ar",
            Gender = NormalizeGender(request.Gender)
        };

        _db.Users.Add(user);
        await _db.SaveChangesAsync(cancellationToken);

        return await IssueAuthResponseAsync(user, cancellationToken);
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken cancellationToken = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, cancellationToken);

        if (user is null || string.IsNullOrEmpty(user.PasswordHash) || !_passwordHasher.VerifyPassword(request.Password, user.PasswordHash))
            throw new UnauthorizedException("Invalid email or password.");

        return await IssueAuthResponseAsync(user!, cancellationToken);
    }

    public async Task<AuthResponse> GoogleSignInAsync(GoogleAuthRequest request, CancellationToken cancellationToken = default)
    {
        var payload = await _googleValidator.ValidateIdTokenAsync(request.IdToken, cancellationToken);
        var normalizedEmail = payload.Email.Trim().ToLowerInvariant();

        var user = await _db.Users.FirstOrDefaultAsync(
            u => u.GoogleSubjectId == payload.SubjectId || u.Email == normalizedEmail,
            cancellationToken);

        if (user is null)
        {
            user = new User
            {
                Email = normalizedEmail,
                DisplayName = string.IsNullOrWhiteSpace(payload.DisplayName) ? normalizedEmail.Split('@')[0] : payload.DisplayName,
                GoogleSubjectId = payload.SubjectId,
                PreferredLanguage = request.PreferredLanguage is "en" ? "en" : "ar",
                Gender = NormalizeGender(request.Gender)
            };
            _db.Users.Add(user);
        }
        else if (string.IsNullOrEmpty(user.GoogleSubjectId))
        {
            user.GoogleSubjectId = payload.SubjectId;
            user.UpdatedAtUtc = DateTime.UtcNow;
        }

        await _db.SaveChangesAsync(cancellationToken);
        return await IssueAuthResponseAsync(user, cancellationToken);
    }

    public async Task<AuthResponse> RefreshTokenAsync(RefreshTokenRequest request, CancellationToken cancellationToken = default)
    {
        var hash = _jwt.HashToken(request.RefreshToken);
        var existing = await _db.RefreshTokens
            .Include(r => r.User)
            .FirstOrDefaultAsync(r => r.TokenHash == hash, cancellationToken);

        if (existing is null || !existing.IsActive || existing.User is null)
            throw new UnauthorizedException("Invalid or expired refresh token.");

        var newRawRefresh = _jwt.GenerateRefreshToken();
        var newHash = _jwt.HashToken(newRawRefresh);

        existing.RevokedAtUtc = DateTime.UtcNow;
        existing.ReplacedByTokenHash = newHash;

        _db.RefreshTokens.Add(new RefreshToken
        {
            UserId = existing.UserId,
            TokenHash = newHash,
            ExpiresAtUtc = DateTime.UtcNow.AddDays(30)
        });

        await _db.SaveChangesAsync(cancellationToken);

        var (accessToken, expiresAt) = _jwt.GenerateAccessToken(existing.User);
        var (limit, used) = await _quotaService.GetUsageTodayAsync(existing.User.Id, cancellationToken);

        return new AuthResponse(
            accessToken,
            newRawRefresh,
            expiresAt,
            MapProfile(existing.User, limit, used));
    }

    public async Task<UserProfileDto> GetProfileAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, cancellationToken)
            ?? throw new NotFoundException("User not found.");

        var (limit, used) = await _quotaService.GetUsageTodayAsync(userId, cancellationToken);
        return MapProfile(user, limit, used);
    }

    public async Task<UserProfileDto> UpdateProfileAsync(Guid userId, UpdateProfileRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, cancellationToken)
            ?? throw new NotFoundException("User not found.");

        if (!string.IsNullOrWhiteSpace(request.DisplayName))
            user.DisplayName = request.DisplayName.Trim();
        if (request.PreferredLanguage is "ar" or "en")
            user.PreferredLanguage = request.PreferredLanguage;
        if (!string.IsNullOrWhiteSpace(request.City))
            user.City = request.City.Trim();
        if (request.Latitude.HasValue)
            user.Latitude = request.Latitude.Value;
        if (request.Longitude.HasValue)
            user.Longitude = request.Longitude.Value;
        if (!string.IsNullOrWhiteSpace(request.Gender))
            user.Gender = NormalizeGender(request.Gender);

        user.UpdatedAtUtc = DateTime.UtcNow;
        await _db.SaveChangesAsync(cancellationToken);

        var (limit, used) = await _quotaService.GetUsageTodayAsync(userId, cancellationToken);
        return MapProfile(user, limit, used);
    }

    public async Task DeleteAccountAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == userId, cancellationToken)
            ?? throw new NotFoundException("User not found.");

        await _storage.DeleteUserFolderAsync(userId, cancellationToken);

        var wearLogs = await _db.WearLogs.Where(w => w.UserId == userId).ToListAsync(cancellationToken);
        _db.WearLogs.RemoveRange(wearLogs);

        var outfitIds = await _db.Outfits.Where(o => o.UserId == userId).Select(o => o.Id).ToListAsync(cancellationToken);
        var outfitItems = await _db.OutfitItems.Where(oi => outfitIds.Contains(oi.OutfitId)).ToListAsync(cancellationToken);
        _db.OutfitItems.RemoveRange(outfitItems);

        var outfits = await _db.Outfits.Where(o => o.UserId == userId).ToListAsync(cancellationToken);
        _db.Outfits.RemoveRange(outfits);

        var garments = await _db.Garments.Where(g => g.UserId == userId).ToListAsync(cancellationToken);
        _db.Garments.RemoveRange(garments);

        var tokens = await _db.RefreshTokens.Where(r => r.UserId == userId).ToListAsync(cancellationToken);
        _db.RefreshTokens.RemoveRange(tokens);

        var usages = await _db.AiUsages.Where(a => a.UserId == userId).ToListAsync(cancellationToken);
        _db.AiUsages.RemoveRange(usages);

        _db.Users.Remove(user);
        await _db.SaveChangesAsync(cancellationToken);
    }

    private async Task<AuthResponse> IssueAuthResponseAsync(User user, CancellationToken cancellationToken)
    {
        var (accessToken, expiresAt) = _jwt.GenerateAccessToken(user);
        var rawRefresh = _jwt.GenerateRefreshToken();

        _db.RefreshTokens.Add(new RefreshToken
        {
            UserId = user.Id,
            TokenHash = _jwt.HashToken(rawRefresh),
            ExpiresAtUtc = DateTime.UtcNow.AddDays(30)
        });
        await _db.SaveChangesAsync(cancellationToken);

        var (limit, used) = await _quotaService.GetUsageTodayAsync(user.Id, cancellationToken);
        return new AuthResponse(accessToken, rawRefresh, expiresAt, MapProfile(user, limit, used));
    }

    private static string NormalizeGender(string? raw) => raw?.Trim().ToLowerInvariant() switch
    {
        "male" or "m" => "Male",
        "female" or "f" => "Female",
        _ => "Unspecified"
    };

    private static UserProfileDto MapProfile(User user, int limit, int used) => new(
        user.Id,
        user.Email,
        user.DisplayName,
        user.PreferredLanguage,
        user.City,
        user.Latitude,
        user.Longitude,
        limit,
        used,
        user.Gender);
}
