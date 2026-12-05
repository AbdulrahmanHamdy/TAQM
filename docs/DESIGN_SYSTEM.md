# TAQM (طقم) — Tailor's Workshop Design System

> **"كل قطعة ليها طقمها." — Every piece has its match.**

## 1. Design Direction: *The Tailor's Workshop (مشغل الخياط)*

TAQM rejects generic white card grids, neon gradients, and sterile templates. Its visual language is grounded in the tactile craft of a bespoke tailor's atelier:

- **Materials & Surfaces:** Raw linen, unbleached cotton canvas, drafting paper patterns, woven care tags, and pressed forest-felt worktables.
- **Craft Details:** Running-stitch dashed dividers (`CustomPainter`), notched fabric-tag badges, subtle paper/linen grain overlays, brass tailor pins for selection indicators, and a gentle hanger-swing animation on save.
- **Moodboard Composition:** The Closet Home screen arranges pieces as an editorial cut-out moodboard with organic sizing and subtle ±2° rotation rather than a rigid uniform grid.
- **Adaptive Closet Palette:** TAQM samples the dominant hue & luminance of the garments actually stored in the user's closet to subtly tint surface accents and moodboard backdrops—always constrained to accessible WCAG AA contrast ratios. Empty closets default to the signature **Tailor Forest & Warm Linen** palette.

---

## 2. Official Brand & Color Tokens

Derived directly from the official TAQM (طقم) crest:

### 2.1 Core Brand Palette
| Token | Hex | Role |
|---|---|---|
| `forestDeep` | `#163621` | Primary brand anchor, crest background, primary CTA in Light mode |
| `forestShadow` | `#0E2416` | Deep shadow felt, dark splash anchor |
| `tailorGreen` | `#2D5836` | Blazer green, active tab pill, secondary surfaces |
| `sageThread` | `#7B9F63` | Stitching accent, swoosh highlight, success states |
| `oliveStitch` | `#4E744C` | Trouser olive, secondary tag outline |
| `warmLinen` | `#F6F0E0` | Primary light background, crest typography & hanger |
| `parchmentCream` | `#FFFDF7` | Elevated light card / paper pattern surface |
| `sandPattern` | `#EAE1CC` | Input fill, muted surface, ruler ticks |
| `brassPin` | `#B88A44` | Warm highlight, star/favorite pin, premium stitch |
| `terracottaChalk` | `#C26B4A` | Tailor chalk warm accent, warning / unworn alert |
| `crimsonThread` | `#B83B3B` | Error / destructive action |

### 2.2 Light Theme Semantic Mapping (`TailorLinenLight`)
- `background`: `#F6F0E0` (`warmLinen`)
- `surface`: `#FFFDF7` (`parchmentCream`)
- `surfaceVariant`: `#EAE1CC` (`sandPattern`)
- `primary`: `#163621` (`forestDeep`)
- `onPrimary`: `#F6F0E0` (`warmLinen`)
- `secondary`: `#4E744C` (`oliveStitch`)
- `onSecondary`: `#FFFDF7`
- `tertiary`: `#B88A44` (`brassPin`)
- `onSurface`: `#16211A` (Charcoal Ink — contrast > 13:1 on `warmLinen`)
- `onSurfaceMuted`: `#4F5D53` (Slate Thread — contrast > 6:1)
- `outlineStitch`: `#C8BEA5` (Drafting Line)

### 2.3 Dark Theme Semantic Mapping (`NightAtelierDark`)
- `background`: `#0D1912` (Deep Night Felt)
- `surface`: `#15261C` (Elevated Dark Cloth)
- `surfaceVariant`: `#1E3527` (Tailor Chalkboard)
- `primary`: `#8FB577` (Luminous Sage Thread)
- `onPrimary`: `#0D1912`
- `secondary`: `#D9CEB2` (Aged Linen)
- `tertiary`: `#D4A85C` (Warm Brass)
- `onSurface`: `#F4EFE0` (Warm Linen Ink — contrast > 12:1)
- `onSurfaceMuted`: `#A5B5A9` (Muted Sage)
- `outlineStitch`: `#2E4A39` (Dark Seam)

### 2.4 Adaptive Closet Palette Algorithm
1. Whenever closet garments change, compute a weighted histogram of `primaryColor` hex values across non-neutral pieces (excluding pure black/white/grey if chromatic pieces >= 3; otherwise produce a refined monochrome charcoal-linen tint).
2. Blend the dominant closet color at **8%–14% opacity** into `surfaceTint` and `moodboardBackdrop`, clamping HSL lightness/saturation so `onSurface` contrast never drops below **4.5:1**.

---

## 3. Typography

- **Arabic Primary UI & Display:** `IBM Plex Sans Arabic` (SIL Open Font License 1.1) — crisp, geometric-humanist Arabic legibility with balanced proportions at 11sp tags and 28sp display headers.
- **Arabic Editorial / Crest Accent:** `Amiri` or `Readex Pro` (OFL 1.1) for poetic taglines and seasonal lookbook titles.
- **Latin Secondary & Numerals:** `Plus Jakarta Sans` / `IBM Plex Sans` (OFL 1.1) for clean pairing on bilingual labels and tabular metrics (`tabularFigures`).
- **Font Loading:** Google Fonts (`google_fonts` package) with graceful system fallback (`Cairo` / `Roboto`) for strict offline first-boot resilience.

### Type Scale
| Style | Size / Line Height | Weight | Usage |
|---|---|---|---|
| `displayLarge` | 30 / 38 | Bold (700) | Onboarding & Lookbook titles |
| `headlineMedium` | 22 / 30 | SemiBold (600) | Screen headers ("الدولاب", "ابنيلي طقم") |
| `titleMedium` | 16 / 24 | SemiBold (600) | Garment title, outfit card name |
| `bodyMedium` | 14 / 22 | Regular (400) | AI stylist rationale, wear notes |
| `labelMedium` | 12 / 16 | Medium (500) | Fabric care tags, category chips |
| `labelSmall` | 11 / 14 | Medium (500) | Stitch measurements, cost-per-wear badges |

---

## 4. Spacing, Radius & Craft Primitives

- **Base Grid:** `4px` (`xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`, `2xl=32`).
- **Minimum Touch Target:** `48x48dp` across all buttons, garment tiles, and swap handles.
- **Border Radii:**
  - `tagRadius`: `6px` (woven clothing label with punched grommet dot)
  - `patternRadius`: `14px` (drafting card with subtle stitch inset border)
  - `squircleRadius`: `24px` (brand crest & modal sheets)
- **Custom Primitives (`mobile/lib/core/widgets/`):**
  - `StitchDivider`: dashed running-stitch line with optional center needle/scissor ornament.
  - `FabricTag`: notched clothing label pill with grommet circle and tactile border.
  - `PaperPatternCard`: cream/felt card with corner drafting crosshairs and optional running-stitch inner border.
  - `HangerSaveAnimation`: bespoke spring-pendulum hanger sway + stitch-check feedback when saving a garment or outfit.

---

## 5. Localization & RTL Rules

- **Primary Locale:** `ar` (Arabic, RTL, Egyptian-friendly warm microcopy clear across Arab dialects).
- **Secondary Locale:** `en` (English, LTR).
- **Strict Mirroring:** Use `EdgeInsetsDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, and `TextDirection` awareness throughout. Asymmetric directional icons (arrows, chevrons, stitch progress) mirror automatically in RTL.
- **Numbers:** Consistent Western/Arabic numerals (`0-9`) for prices, wear counts, and dates so tabular layouts stay crisp in both `ar` and `en`.

---

## 6. Motion & Feedback

- **Durations:** Micro-interactions `180ms` (`Curves.easeOutCubic`), Hanger pendulum `650ms` (`Curves.elasticOut`), Hero garment transitions `320ms`.
- **Accessibility:** Respect `MediaQuery.disableAnimationsOf(context)` (`reduceMotion`), provide `Semantics` labels on every cut-out garment card, canvas slot, and icon button.
