# Taqm (طقم) — Full Project Prompt

You are a senior full-stack engineer and product designer. Build **Taqm (طقم)**, a mobile app that turns a user's real wardrobe into a digital closet and uses Gemini to build outfits from the clothes they actually own. Work in phases, finish each phase fully, and ask me only when a decision truly blocks you.

---

## 1. Product

- **Name:** Taqm (Arabic: طقم, meaning "a coordinated set of pieces").
- **Tagline ideas:** "لبسك طقم." / "كل قطعة ليها طقمها."
- **Audience:** Egyptian and Arabic-speaking users first, public release (not private use). Arabic (RTL) is the primary language, English is secondary. Both must be fully supported.
- **Core promise:** photograph your clothes once, then get ready-made outfits every day from your own closet.

## 2. Tech stack (fixed)

- **Mobile:** Flutter (Android + iOS), state management with Riverpod, routing with go_router, local storage with Drift (SQLite) for offline-first closet access.
- **Backend:** ASP.NET Core Web API (.NET 8), EF Core, SQL Server, JWT auth. Hosted on **MonsterASP.NET**.
- **AI:** Google Gemini API, called **only from the backend**. The API key must never exist in the mobile app or in Git.
- **Images:** Background removal on-device (Google ML Kit subject segmentation or an equivalent Flutter package). Image storage: use external object storage (Cloudflare R2 or Cloudinary) and store only URLs in the database, unless MonsterASP storage limits are confirmed to be enough. Make the storage provider swappable behind an interface.
- **Distribution:** Public GitHub repo, with GitHub Actions that build a signed release APK and attach it to a GitHub Release when a version tag (`v*`) is pushed. Prepare the project for later Google Play / App Store publishing.
- **Monorepo layout:**
  ```
  taqm/
    mobile/        (Flutter app)
    backend/       (ASP.NET Core solution)
    docs/          (architecture, API reference, design notes)
    .github/workflows/
  ```

## 3. Features

1. **Closet (الدولاب):** add a piece from camera or gallery, background removed automatically, Gemini fills in type, colors, style, season, and formality (user can edit). Categories: tops, bottoms, outerwear, shoes, accessories. Filter by category, color, season. Edit and delete pieces.
2. **Build me an outfit (ابنيلي لاوتفيت):** user describes the occasion or mood in free text (and optionally weather). Backend sends the closet metadata to Gemini and returns 3 outfit options, each with the list of piece IDs and a short reason. Only pieces that exist in the user's closet may be used.
3. **Outfit canvas:** each outfit is shown as a flat-lay where the user can drag, swap a piece with an alternative from the closet, and save.
4. **Diary (اليوميات):** log what was worn today, see pieces not worn for 30+ days.
5. **Stats (الإحصائيات):** most worn pieces, unused pieces, wear count per category, cost-per-wear if the user entered a price.
6. **Week planner (الأسبوع):** plan outfits for the next 7 days using a weather forecast (Open-Meteo, no key needed).
7. **Accounts:** email/password and Google sign-in, JWT access + refresh tokens, account deletion that removes all user data and images (required by app stores).
8. **Offline-first:** the closet is readable offline. Writes made offline sync when the connection returns.

## 4. Gemini integration (backend)

- Use a typed `IGeminiService` with two operations:
  1. `AnalyzeGarmentAsync(image)` returns structured JSON: `category`, `subType`, `primaryColor`, `secondaryColors[]`, `pattern`, `season[]`, `formality (1-5)`, `styleTags[]`.
  2. `GenerateOutfitsAsync(closetItems, occasion, weather, preferences)` returns up to 3 outfits as JSON: `{ name, itemIds[], reason }`.
- Force structured output with a JSON response schema. Validate every response server-side: reject unknown item IDs, ensure each outfit has at least a top and bottom (or a one-piece) plus shoes, and retry once on invalid output.
- Treat all user text and image metadata as untrusted input to the prompt (prompt-injection safe: never let user text change system instructions or reach other users' data).
- **Cost and abuse control:** per-user daily quota for AI calls (configurable), cache garment analysis by image hash, request size limits, rate limiting middleware. Handle Gemini 429/5xx with exponential backoff and a friendly error to the app.
- Keep a single API key in server configuration (environment variable / MonsterASP config). If I later need more capacity, design the service so the key and model name are configurable, and recommend a paid tier rather than rotating many free keys.
- Model name must be a config value, not hardcoded.

## 5. Backend design

- Clean layered structure: `Api` (controllers/minimal endpoints), `Application` (services, DTOs, validators with FluentValidation), `Domain` (entities), `Infrastructure` (EF Core, Gemini client, storage, email).
- Entities: `User`, `Garment`, `Outfit`, `OutfitItem`, `WearLog`, `RefreshToken`, `AiUsage`.
- Endpoints (REST, versioned `/api/v1`): auth (register, login, refresh, google, delete-account), garments (CRUD + analyze), outfits (generate, save, list, delete), wear-logs, stats, sync.
- Swagger/OpenAPI, global exception handling with ProblemDetails, structured logging (Serilog), health check endpoint, CORS configured, HTTPS only.
- EF Core migrations, seed nothing sensitive. Provide a MonsterASP deployment guide (publish profile / web deploy, connection string, environment variables).
- Unit tests for the Gemini output validator and quota logic; integration tests for auth and garment endpoints.

## 6. Mobile design (NOT a generic template)

The design must feel original and crafted, not like a default Material or AI-generated UI. Do not use stock white card grids, default purple gradients, or generic icon sets. Direction:

- **Concept:** "a tailor's workshop." Visual language borrowed from fabric, stitching, patterns, tags, and paper sewing patterns.
- **Home screen:** a moodboard-style collage with irregularly sized, slightly rotated cut-out pieces, not a uniform grid.
- **Adaptive palette:** the app theme extracts dominant colors from the user's closet and tints the interface accordingly (mostly black and beige closet gives a monochrome neutral app). Provide a sensible default palette for empty closets.
- **Details:** stitch-line dividers, fabric-tag shaped labels, subtle paper and cloth textures, a hanger animation when a piece is saved, smooth hero transitions between closet and piece details.
- **Typography:** a characterful Arabic typeface paired with a clean Latin one (for example Readex Pro or IBM Plex Sans Arabic for UI, with a distinctive display face for headings). Verify the fonts' licenses.
- **RTL first:** layouts mirror correctly, Arabic numerals handled consistently, all strings in ARB files (ar, en).
- **Dark and light themes**, accessible contrast, minimum touch targets, screen-reader labels.
- **Outfit view:** flat-lay canvas with drag and swap, plus an optional simplified mannequin silhouette.
- **Logo:** the Arabic letters ط ق م drawn as separate fabric pieces joined by a single running stitch. Deliver an SVG master, an adaptive Android icon, an iOS icon, and a splash screen. Keep the mark readable at 48px.

Produce a short design system document first (colors, type scale, spacing, components, motion) and build the UI from it.

## 7. Security and privacy

- No secrets in the repo (use `.env.example`, user-secrets, and GitHub Actions secrets).
- Validate image type and size server-side, strip EXIF metadata (including location) from uploads.
- Users can only access their own data (enforce ownership checks on every query).
- Privacy policy and terms placeholders, account deletion flow, minimal data collection.
- Disclose in-app that images and closet metadata are sent to Google's Gemini API for processing.

## 8. CI/CD

- GitHub Actions: `mobile-ci` (analyze + test on PRs), `backend-ci` (build + test on PRs), `release-android` (build signed APK/AAB on tag, upload to GitHub Release with changelog).
- Document how to create the Android keystore and store it as GitHub secrets.
- Semantic versioning, `CHANGELOG.md`, conventional commits.

## 9. Build order (finish each phase before the next)

1. **Phase 0:** repo scaffolding, design system document, logo concepts (SVG), folder structure.
2. **Phase 1:** Flutter app shell, theme, localization (ar/en), closet screen with local database, add-piece flow with camera/gallery and on-device background removal. No backend yet.
3. **Phase 2:** .NET backend with auth, garments CRUD, image storage, migrations, tests. Connect the app (auth + sync).
4. **Phase 3:** Gemini garment analysis end to end.
5. **Phase 4:** Outfit generation, outfit canvas, saving outfits.
6. **Phase 5:** Diary, stats, week planner with weather.
7. **Phase 6:** Polish: animations, empty states, error states, offline sync edge cases, accessibility pass.
8. **Phase 7:** CI/CD, signed release APK on GitHub, README with screenshots, store-readiness checklist.

## 10. Working rules

- Show the plan for a phase before coding it, then implement it completely, with tests where they matter.
- Prefer small, reviewable commits. Keep code idiomatic, typed, and documented where non-obvious.
- All user-facing text goes through localization; write natural Egyptian-friendly Arabic microcopy that is still clear to other Arabic speakers.
- Never invent API keys, endpoints, or package names: verify packages exist and are maintained before adding them.
- At the end of each phase, report: what was built, how to run it, what is left, and any decision I need to make.

## 11. Open decisions (propose a default, I will confirm)

- Image storage provider (R2 vs Cloudinary vs MonsterASP storage).
- Free vs paid features and the daily AI quota number.
- Final logo direction after seeing the three concepts.
- Domain name (taqm.app or alternatives) and store listing names.
