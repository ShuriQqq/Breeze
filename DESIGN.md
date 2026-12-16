# Breeze — Design Contract (`DESIGN.md`)

> **Design Read:** Reading this as **Breeze**, a 100% offline personal daily micro-journal for reflective mobile and desktop writers (Android + Windows desktop), **Anime-Editorial Sky & Stationery + Kinetic Material 3 Expressive** / **Spring-driven Breeze Physics**, **Expressive** register, dials **V8 / M8 / D4**.

## 1. Identity & Physical-Object Voice

- **Three physical objects:** a sunlit Hokkaido field postcard, a brushed porcelain wind-chime, a cloth-bound pocket notebook catching an afternoon gust.
- **Core tension:** **Expressive outside, calm inside.** Navigation docks, hero postcards, streak tokens, weather emblems, calendar tiles, and celebrations carry playful kinetic M3E energy; the reading and writing canvas preserves generous breathing room and effortless legibility.
- **Primary action (#1):** **Write Today** (capture a thought into Today's Stream). Owns the bottom-third thumb zone on phones and the top anchor of the expressive rail on desktop.
- **Mascot — Pip (the Mousy Wind Bird):** A tiny, round, soft-feathered wind bird inspired by the *Shima-enaga* (Hokkaido long-tailed tit) and windswept sparrow. Drawn in crisp anime cel-ink vector strokes with fluttering crest feathers, glossy catchlight eyes, apricot cheek blush, and reactive states (`idle`, `curious`, `sunny`, `breezy`, `calm`, `cloudy`, `rainy`, `celebrate`). Tapping Pip triggers a spring hop and feather-flutter.

## 2. Dials

| Dial | Value | Enforcement |
|---|---|---|
| `DESIGN_VARIANCE` | **8** | Bespoke sky-postcard hero compositions, asymmetric Bento layouts on wide desktop, organic M3E morphing shapes on badges/tokens while preserving native navigation & back gestures. |
| `MOTION_INTENSITY` | **8** | Real M3E spring physics (`expressiveFastSpatial`, `expressiveDefaultSpatial`, `expressiveSlowSpatial`, `expressiveEffects`), live `RoundedPolygon` shape morphing, gentle living sky atmosphere, and Pip flight choreography. Strictly respects `MediaQuery.disableAnimations` and the in-app `Reduce motion` toggle. |
| `VISUAL_DENSITY` | **4** | Airy editorial spacing (4pt scale), generous section breathing room, capped reading column (`720dp`) on wide screens. |

## 3. Color System (Light & Designed Dark Modes)

All palettes are tuned beyond raw `ColorScheme.fromSeed`, use the M3 surface-container ladder for depth (never drop shadows in dark mode, never `#000000` surfaces or `#FFFFFF` dark text), and maintain ≥ 4.5:1 contrast for body text and ≥ 3:1 for large text and controls.

| Palette | Brand Primary | Warm / Streak Accent | Sky Highlight | Light Base | Dark Base |
|---|---|---|---|---|---|
| **Morning Breeze** *(Default)* | `#0B7E7E` (Airy Teal) | `#E86348` (Persimmon Coral) | `#F5C249` (Sunbeam Gold) | `#FAF7F0` (Washi Alabaster) | `#0E1518` (Starlit Slate) |
| **Meadow** | `#247350` (Botanical Moss) | `#D97E2A` (Marigold) | `#A9DFBF` (Mint Dew) | `#F6FAF4` (Soft Linen) | `#0D1612` (Pine Night) |
| **Peach Sky** | `#2D639B` (Twilight Sky) | `#E05A4B` (Sunset Peach) | `#FFD89B` (Golden Hour) | `#FCF7F3` (Porcelain Blush) | `#111520` (Twilight Indigo) |
| **Sakura Wind** | `#B8436B` (Plum Blossom) | `#E07A48` (Warm Apricot) | `#FAD2E1` (Petal Mist) | `#FDF7F8` (Blossom Washi) | `#171116` (Evening Plum) |
| **Dynamic Color** | Android 12+ wallpaper seed | Harmonized secondary | Harmonized tertiary | Wallpaper-derived | Wallpaper-derived |

## 4. Typography (100% Offline Bundled Variable Fonts)

- **Display & Headings:** `BricolageGrotesque` (`assets/fonts/BricolageGrotesque-Variable.ttf`) — quirky calligraphic warmth with expressive negative tracking on display sizes and `height >= 1.12` (descender-safe floor).
- **Body, UI & Tabular Metrics:** `HankenGrotesk` (`assets/fonts/HankenGrotesk-Variable.ttf` + italic) — crisp humanist readability at `16sp` (`height: 1.5`) and `FontFeature.tabularFigures()` on streaks, timestamps, and metrics.

## 5. Shape, Spacing & Adaptive Tokens

- **Spacing (4pt grid):** `xs=4, sm=8, md=12, lg=16, xl=24, xxl=32, xxxl=48`.
- **Radius language:** Soft expressive rounded (`sm=12, md=18, lg=24, xl=28, pill=999`) paired with authentic M3E `RoundedPolygon` shapes (`sunny`, `cookie9Sided`, `cookie12Sided`, `clover4Leaf`, `softBurst`, `arch`, `slanted`, `pill`) on badges, emblems, and interactive toggles.
- **Window size classes:**
  - Compact (`< 720dp`): Floating pill bottom navigation dock + morphing Write squircle FAB.
  - Medium / Expanded (`>= 720dp`): Expressive floating left Navigation Rail with Pip perched at top + centered adaptive sanctuary (`maxWidth: 820dp` for dashboards/Bento, `720dp` for reading streams).

## 6. Decisions Log

- **2026-12-16:** Initial redesign contract locked on `redesign/kinetic-expressive` worktree. Bundled `BricolageGrotesque` + `HankenGrotesk` offline to keep zero `INTERNET` permission. Added `Sakura Wind` 4th palette and Pip the Mousy Wind Bird mascot.
