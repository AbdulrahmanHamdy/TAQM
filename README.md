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

- **Closet (الدولاب):** Organic moodboard collage, adaptive palette tinted by your closet's colors, camera/gallery capture with on-device ML Kit background removal, Gemini garment tagging, category/color/season/favorite filters.
- **Build Me an Outfit (ابنيلي طقم):** Free-text occasion + live Open-Meteo weather context -> up to 3 curated outfits validated strictly against garments you own.
- **Flat-Lay Outfit Canvas:** Drag, scale, rotate, toggle dressmaker mannequin silhouette, and tap any garment to swap with alternatives from your closet.
- **Wear Diary & Stats:** Log daily outfits/pieces, surface pieces unworn for 30+ days, category wear breakdown, and Cost-Per-Wear ranking.
- **7-Day Week Planner:** Schedule outfits across the upcoming week alongside 7-day Open-Meteo weather forecasts.
- **Offline-First Sync:** Reads & writes work offline in Drift SQLite with automatic outbox sync to `/api/v1/sync`.
- **Arabic RTL & English:** Egyptian-friendly Arabic microcopy as primary RTL experience + full English support, Light ("Warm Linen") & Dark ("Night Atelier") themes.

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
