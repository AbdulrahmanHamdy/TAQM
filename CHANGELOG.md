# Changelog

All notable changes to **TAQM (طقم)** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-06

### Added & Redesigned
- **Batch Multi-Image Wardrobe Upload:** Multi-gallery selection, camera capture queue, duplicate filtering, controlled concurrency, per-item status progression, and failed-item retry without duplicates.
- **Permanent Transparent PNG & Original Storage:** Separate `OriginalImageUrl` and alpha-preserving PNG `ProcessedImageUrl` columns (EF Core `AddOriginalAndProcessedImageUrls` + Drift schema v2) + `/api/v1/garments/upload-pair`.
- **Mannequin-Free Flat-Lay Studio & Share:** Adaptive `FlatLayOutfitView` displaying transparent clothing pieces arranged naturally with piece details, wardrobe swap, layout recalculation, and PNG export sharing.
- **Fit Check AI & Wardrobe Upgrade Flow:** Memory-only `/api/v1/fit-check/analyze` & `/api/v1/fit-check/improve` endpoints with strict closet ownership validation, non-judgmental styling feedback, accept/skip closet swaps, and Before/After flat-lay comparison.
- **Calm Editorial UI/UX Redesign:** Warm Off-White (`#F5F4F0`), Soft White (`#FFFFFF`), Light Stone (`#E9E7E2`), Charcoal (`#30343B`), Muted Slate (`#748091`), Soft Blue Accent (`#8999AC`), dedicated Home screen, and clean 2-column wardrobe grid.

## [1.0.0] - 2026-12-05

### Added
- Initial monorepo structure (`mobile/`, `backend/`, `docs/`, `.github/workflows/`).
- Tailor's Workshop Design System (`docs/DESIGN_SYSTEM.md`) and System Architecture (`docs/ARCHITECTURE.md`).
- Official TAQM (طقم) SVG master logo, 48px compact stitched monogram, and splash screen.
- ASP.NET Core 8 Clean Architecture backend with SQL Server, EF Core migrations, JWT + Google auth, Gemini AI integration, and MonsterASP deployment guide.
- Flutter offline-first mobile app with Drift SQLite, Riverpod, go_router, Arabic RTL & English localization, adaptive closet theming, AI outfit canvas, diary, stats, and 7-day weather planner.
- GitHub Actions CI/CD workflows (`mobile-ci`, `backend-ci`, `release-android`).
