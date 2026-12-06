# TAQM (طقم) — Digital Wardrobe & AI Outfit Stylist

> **كل قطعة ليها طقمها — Every piece has its match.**

TAQM turns your real wardrobe into an offline-first digital closet and uses Google Gemini (exclusively from the backend) to catalog pieces and craft outfits from clothes you actually own.

---

## Repository Layout

```text
TAQM/
├── mobile/                  # Flutter (Android + iOS) app — Riverpod, go_router, Drift SQLite, ML Kit
├── backend/                 # ASP.NET Core 8 Clean Architecture Web API (SQL Server + EF Core + Gemini)
│   ├── src/Taqm.Domain/
│   ├── src/Taqm.Application/
│   ├── src/Taqm.Infrastructure/
│   ├── src/Taqm.Api/
│   └── tests/
├── docs/
│   ├── DESIGN_SYSTEM.md     # Tailor's Workshop visual language, palette, typography & motion
│   ├── ARCHITECTURE.md      # Clean Architecture, offline sync & security controls
│   ├── MONSTERASP_DEPLOYMENT.md
│   ├── STORE_READINESS.md
│   └── brand/               # Official SVG master logo, 48px monogram, splash & reference crest
└── .github/workflows/       # mobile-ci, backend-ci, release-android
```

## Key Features

- **Home & Fit Check AI:** Calm studio home showcasing Today's Outfit flat-lay, quick wardrobe shortcuts, and **Fit Check AI** (camera/gallery outfit evaluation + real wardrobe replacement suggestions with Before/After flat-lay comparison; Fit Check photos are never stored permanently).
- **Closet (دولابي):** Clean 2-column wardrobe grid, single & **multi-image batch upload**, camera/gallery capture with on-device ML Kit background removal, permanent cloud storage for both original and alpha-transparent PNG cutouts, Gemini tagging, sorting, and filtering.
- **Build Me an Outfit & Flat-Lay Studio:** Free-text occasion + live Open-Meteo weather context -> up to 3 outfits displayed as natural **mannequin-free flat-lay compositions** using transparent garments, with drag/swap/recalculate layout and PNG image sharing.
- **Wear Diary & Stats:** Log daily outfits/pieces, surface pieces unworn for 30+ days, category wear breakdown, and Cost-Per-Wear ranking.
- **7-Day Week Planner:** Schedule outfits across the upcoming week alongside 7-day Open-Meteo weather forecasts.
- **Offline-First Sync:** Reads & writes work offline in Drift SQLite (schema v2) with automatic outbox sync to `/api/v1/sync`.
- **Arabic RTL & English:** Egyptian-friendly Arabic microcopy as primary RTL experience + full English support, Light ("Warm Off-White") & Dark ("Night Slate") themes.

## Quick Start

### Backend (.NET 8)
```powershell
cd backend
dotnet test Taqm.sln
dotnet run --project src/Taqm.Api
```

### Mobile (Flutter)
```powershell
cd mobile
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run --dart-define=TAQM_API_BASE_URL=https://taqm.runasp.net/api/v1
```

## Live Production Endpoints (MonsterASP.NET)
- **API Base:** `https://taqm.runasp.net/api/v1`
- **Swagger UI:** `https://taqm.runasp.net/swagger`
- **Health Check:** `https://taqm.runasp.net/health`
