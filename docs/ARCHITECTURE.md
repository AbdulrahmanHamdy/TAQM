# TAQM (طقم) — System Architecture

## 1. High-Level Topology

```text
+------------------------------------------------------------------+
|                    Flutter Mobile App (Android / iOS)             |
|  Riverpod (State) + go_router (Nav) + Drift SQLite (Offline-1st) |
|  On-Device Background Removal + Image Compression + EXIF Strip   |
+-------------------------------+----------------------------------+
                                | HTTPS / REST (/api/v1) + JWT
                                v
+------------------------------------------------------------------+
|                 ASP.NET Core 8 Web API (MonsterASP.NET)          |
|  Api -> Application (FluentValidation) -> Domain -> Infrastructure|
|  Serilog + ProblemDetails + Rate Limiting + Health Checks        |
+----------------+------------------------------+------------------+
                 |                              |
                 v                              v
      +---------------------+       +------------------------+
      |   SQL Server (EF8)  |       | Google Gemini API      |
      | Users, Garments,    |       | (Backend-Only Key)     |
      | Outfits, WearLogs,  |       | Structured JSON Schema |
      | RefreshTokens,      |       | SHA-256 Cache & Quota  |
      | AiUsage, Cache      |       +------------------------+
      +---------------------+
                 |
                 v
      +---------------------+
      | IImageStorageService|
      | (Local / R2 /       |
      |  Cloudinary)        |
      +---------------------+
```

## 2. Backend Clean Architecture (`backend/`)

- **`Taqm.Domain`**: Pure entities (`User`, `Garment`, `Outfit`, `OutfitItem`, `WearLog`, `RefreshToken`, `AiUsage`, `GarmentAnalysisCache`), enums (`GarmentCategory`, `Season`, `SyncState`), and domain value rules. Zero external dependencies.
- **`Taqm.Application`**: Service interfaces (`IAuthService`, `IGarmentService`, `IOutfitService`, `IGeminiService`, `IImageStorageService`, `IWearLogService`, `IStatsService`, `ISyncService`, `ICurrentUserService`), DTOs, FluentValidation validators, Gemini outfit validation logic (ID ownership check, structural completeness check), and daily AI quota service.
- **`Taqm.Infrastructure`**: EF Core `TaqmDbContext`, SQL Server migrations, JWT token generator + Google ID token validator, Gemini REST client (`HttpClient` + Polly/exponential backoff + SHA-256 image cache), `ImageSharp` server-side validation & EXIF stripping, swappable `IImageStorageService` (`LocalFileStorageService`, `CloudinaryStorageService`, `CloudflareR2StorageService`).
- **`Taqm.Api`**: Versioned `/api/v1/*` controllers, `ProblemDetails` global exception handler, ASP.NET Core rate limiter, Serilog structured logging, Swagger/OpenAPI with Bearer auth, `/health` endpoint.

## 3. Offline-First Sync Strategy (`mobile/`)

- **Local Source of Truth:** Drift (SQLite) stores `garments`, `outfits`, `outfit_items`, `wear_logs`, and a `pending_mutations` outbox (`create`, `update`, `delete`).
- **Reads:** Closet, diary, and stats always read immediately from Drift so the app works seamlessly on flights, subways, or poor networks.
- **Writes:** Local edits mark `syncStatus = pending` and queue a mutation. When connectivity returns or the user triggers sync, the app pushes local mutations to `/api/v1/sync` (with client-generated UUIDs for idempotency) and pulls delta updates since `lastSyncedAt`.

## 4. Security & Privacy Controls

1. **Zero Secrets in Mobile or Git:** Gemini API key, SQL Server connection string, and JWT signing secret reside exclusively on the server (`appsettings.Development.json` locally, MonsterASP config in production).
2. **EXIF Stripping & Image Validation:** Images are validated by magic bytes & size (max 8 MB) and re-encoded server-side to strip GPS/camera EXIF metadata.
3. **Strict Ownership Enforcement:** Every query filters by `UserId == currentUserId`; AI outfit suggestions strictly reject any `garmentId` not owned by the authenticated user.
4. **Prompt-Injection Defense:** User occasion/mood strings and garment metadata are wrapped in structured JSON payloads with system instructions forbidding prompt override or cross-tenant data access.
5. **Account Deletion:** `DELETE /api/v1/auth/account` cascades removal of user garments, outfits, wear logs, AI usage, refresh tokens, and stored image files.
