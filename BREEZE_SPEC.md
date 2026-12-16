# Breeze — Product & Engineering Specification

**Breeze** is a lightweight, cheerful, 100% offline daily micro-journal built in **Flutter** (Android-first). It takes the zero-friction, chat-like daily capture model and replaces Markdown vault files with a local SQLite + FTS5 database, kinetic Material 3 Expressive UI, instant streaks and stats, and single-file portable backups.

---

## 1. Executive Overview & Product Pillars

### Core Pillars
- **Zero-Friction Capture**: Open the app directly into a calm, cheerful Today Hub or toggle `Launch straight to Today's Stream`. Android home-screen widgets and quick shortcuts jump straight into Today's Stream with the keyboard ready.
- **Cheerful, Kinetic Material 3 Expressive UI**: Expressive rounded shapes, spring-physics animations, warm sunlit color palettes, and tactile haptics on chrome, cards, and celebrations—while keeping the writing stream itself calm and uncluttered.
- **SQLite + FTS5 Speed**: Every thought is an independent row in SQLite with full-text indexing (FTS5), delivering instant (<10ms) search, live streaks, heatmaps, and time-of-day stats across 500–5,000+ days without folder scanning.
- **Expandable 10-Minute Moment Cards**: Rapid-fire thoughts sent within 10 minutes gather cleanly into one expandable **Moment Card** (`block_id`), replacing per-message chat bubbles. Tapping any Moment Card expands into a full-screen, bubble-free editorial thread where you can read, edit, star, or append new thoughts directly into that card—and hitting Back shrinks it back into place.
- **100% Local & Private by Design**: No accounts, no cloud sync, no LLM/API calls, and **no `INTERNET` permission** in `AndroidManifest.xml`.
- **Portable Without Lock-In**: Built-in offline **`.breeze.zip`** backup/restore (with duplicate-safe merge) plus human-readable **Markdown (`.zip`)** export.

### Non-Goals (Anti-Bloat Rules)
To keep Breeze fast, focused, and maintainable, the following are **explicitly out of scope**:
- No `INTERNET` permission, cloud sync, user accounts, or remote AI/grammar APIs.
- No folder vaults, file explorer trees, or dual full-document Markdown editor (`WorkspaceScreen`).
- No legacy Margin `.md` vault importer.
- No dual Field Notes / Risograph vs. Material theme branching—one cohesive Material 3 Expressive design system.

---

## 2. Visual Design System & Kinetic Motion (Material 3 Expressive)

### Guiding Principle
**Expressive outside, calm inside**: navigation pills, streak cards, calendar tiles, mood pills, and the Day Completion celebration carry playful kinetic energy, while the reading/writing stream preserves generous whitespace and effortless legibility.

### Curated Light & Dark Palettes
All palettes support full Light and Dark (including high-contrast dark surface) modes, plus optional **Android 12+ Dynamic Color**:

| Palette | Primary Accent | Streak / Warm Accent | Highlight | Light Surface | Dark Surface |
|---|---|---|---|---|---|
| **Morning Breeze** *(Default)* | `#0E8A8A` (Airy Teal) | `#FF7A59` (Apricot Coral) | `#FFD166` (Soft Sunbeam) | `#FBF9F5` (Warm Alabaster) | `#111719` (Deep Slate) |
| **Meadow** | `#2E7D5B` (Fresh Sage) | `#F2994A` (Warm Marigold) | `#B7E4C7` (Mint Dew) | `#F7FAF7` (Soft Linen) | `#101714` (Forest Night) |
| **Peach Sky** | `#3A6EA5` (Clear Sky) | `#F26B5B` (Coral Peach) | `#FFE0B5` (Sunlit Cream) | `#FDF9F6` (Porcelain) | `#13161C` (Twilight) |

- **Primary Ink (Morning Breeze Light)**: `#1A2428` (Deep Slate Ink); Secondary/Muted Ink: `#5A6B72`.

### Typography
- **Display & Headers**: Rounded geometric sans (`Plus Jakarta Sans` or `Outfit`, SemiBold/Bold) for greetings, date headers, and card titles.
- **Body & Compose**: Crisp `16sp` sans-serif with `1.5` line-height for effortless reading and rapid mobile capture.
- **Metrics & Timestamps**: `FontFeature.tabularFigures()` for streak counters, stat cards, and `h:mm a` time-block headers so numbers never jitter when animating.

### Expressive Shapes, Spring Motion & Haptics
- **Shape Hierarchy**:
  - Hero / Stat / Memory cards: `24dp`–`28dp` rounded corners.
  - Bottom navigation pill & filter/mood chips: `999dp` full pill.
  - Entry bubbles: Softly grouped corners (`20dp` outer corners, `8dp` inner corners for consecutive entries within the same 10-minute block).
  - Compose action button: Squircle (`18dp`) that morphs subtly on press.
- **Spring Physics**: Use `SpringSimulation` / `SpringDescription` for bubble send-in, toolbar expansion, pill selection, and celebration badges instead of rigid linear curves. Automatically respect `MediaQuery.disableAnimations` (and an in-app Reduced Motion toggle).
- **Purposeful Haptics**:
  - Light `selectionClick` / `lightImpact`: sending an entry, tapping an inline checkbox, picking a mood, toggling a star.
  - Double-pulse (`heavyImpact` → `140ms` delay → `lightImpact`): completing a day (`Finish / Done`).

---

## 3. Navigation & Entry Points

Breeze uses a **3-tab floating bottom pill bar** paired with a prominent **Write Today** action and top-bar **Search** / **Settings**:

- **Tabs**: `Today` (Hub) · `Calendar` · `Stats`
- **Primary Action**: Floating expressive **Write Today** FAB (morphs into Today's Stream)
- **Top-Bar Utilities**: Instant **Search** icon + **Settings** icon
- **Launch Behavior Toggle**:
  - Default (`Launch straight to Today's Stream = OFF`): App opens on **Today Hub**.
  - Fast-Capture Mode (`Launch straight to Today's Stream = ON`): App opens directly into **Today's Stream** with the compose bar focused; tapping Back returns to the Today Hub.
- **Android Home Widget & App Shortcut**:
  - Home-screen widget (showing current streak + today's entry count/status) and launcher shortcut (`"Today's Journal"`, deep link `breeze://today`) **always** open straight into Today's Stream with the compose input focused.

```mermaid
flowchart TD
    AppLaunch["App Cold / Warm Start"] -->|"Toggle OFF (default)"| Hub["Today Hub (HubScreen)"]
    AppLaunch -->|"Toggle ON"| TodayStream["Today's Stream (StreamScreen)"]
    AndroidWidget["Android Widget / Shortcut (breeze://today)"] -->|"Always straight to capture"| TodayStream

    Hub -->|"Write Today FAB / Today Card"| TodayStream
    Hub -->|"On This Day / Breeze Back / Recent"| PastStream["Past Day Stream (Reading Mode)"]
    Hub -->|"Top Bar Search"| Search["Search & Discovery (SearchScreen)"]
    Hub -->|"Top Bar Settings"| Settings["Settings (SettingsScreen)"]

    Hub <-->|"Bottom Pill Nav"| Calendar["Calendar (CalendarScreen)"]
    Calendar <-->|"Bottom Pill Nav"| Stats["Stats & Streaks (StatsScreen)"]
    Hub <-->|"Bottom Pill Nav"| Stats

    Calendar -->|"Tap Any Date / Breeze Back"| PastStream
    Search -->|"Tap Result (scrolls & highlights entry)"| PastStream
    TodayStream -->|"Back / Day Completed"| Hub
```

---

## 4. Screen Specifications

### 4.1 Today Hub (`HubScreen`)
1. **Cheerful Greeting & Date Header**: Time-aware greeting (*"Good morning"*, *"Good evening"*) with formatted date (`Mon, Dec 14`) plus quick **Search** and **Settings** buttons.
2. **Streak Hero Card**:
   - Current streak count (e.g., `14 days`) with animated spring counter + longest streak badge.
   - **7-Day Kinetic Rhythm Strip**: Mon–Sun pill indicators showing logged, completed (`DONE`), or open days at a glance.
3. **Today's Journal CTA Card** (3 states):
   - `NEW`: *"What's on your mind today?"* + **Start Today** button.
   - `IN PROGRESS`: *"N entries · last logged at h:mm a"* + 1–2 line preview of the latest thought + **Continue Writing**.
   - `COMPLETED`: Warm tinted card with *"Day completed ✨ · N entries"* + **View / Add Note** (users can still add late thoughts after marking a day done).
4. **Memory Cards**:
   - **On This Day**: Appears automatically when entries exist from `1+` years ago on today's month/day (e.g., *"1 year ago today"* with a snippet; tap to open that day).
   - **Breeze Back (Random Memory)**: One-tap button/card that picks a random past day (excluding today and the previously shown random day when `>= 2` past days exist).
5. **Recent Days Strip**: Compact horizontal or short vertical list of the last few active days showing date, optional mood icon, entry count, and a brief snippet.

### 4.2 Daily Stream (`StreamScreen`) & Expanded Moment (`MomentDetailScreen`)
1. **Banner/Date Hero & Compact Utility Row**:
   - Compact top bar with `Breeze` title and quick icons for **Daily Cover**, **Calendar Jump**, and **Theme & Palette**.
   - Unified rounded `28dp` **Banner/Date Hero** (`DayHeroHeader`) displaying **Breeze Logo Mark**, formatted date (`December 14` + `Mon · 2026 · N moments · M thoughts`), **Weather Mood Pill**, and **Finish / Done** pill—scrolling naturally at the top of the `CustomScrollView`.
   - **Optional Weather Mood Pill**: Tap to pick one of 5 cheerful weather moods (`☀️ Sunny`, `🍃 Breezy`, `🌤️ Calm`, `☁️ Cloudy`, `🌧️ Rainy`) or clear it. Never required, never blocks writing.
   - **Optional Notion-Style Daily Cover Banner**: Pick from Gallery/Camera (cropped with a wide `16:9` default preset) to express the day. When omitted, the hero uses a warm Material 3 tonal gradient; when set, it fills the hero with a soft bottom scrim for text contrast.
2. **Load, Focus & Deep-Link Behavior**:
   - **Auto-focus**: Focuses the compose field automatically **only** when opening **Today** or an **empty** day. Historical non-empty days open in calm **reading mode** without popping up the keyboard.
   - **Auto-scroll**: Scrolls smoothly to the bottom on normal open.
   - **Search Deep-Link**: When opened from Search with a `targetEntryId`, opens the matching `MomentDetailScreen`, scrolls to that entry, and pulses a brief soft highlight (`~1200ms`).
3. **Expandable Moment Cards & Bubble-Free Thread (`MomentCard` → `MomentDetailScreen`)**:
   - Rapid thoughts sent from `StreamScreen` within 10 minutes share the same `block_id` and gather into one `MomentCard`; sends after `> 10 minutes` start a new `MomentCard`.
   - Each `MomentCard` shows its timestamp pill, thought count, optional star badge, up to 3 preview entries (with interactive checkboxes), `+N more` pill if longer, and attached photos.
   - Tapping a `MomentCard` expands via `Hero` container-style transition into `MomentDetailScreen`—a clean, bubble-free editorial flow (`EntryFlowItem`) where sending in the compose bar appends directly to that `block_id` regardless of clock time. Back shrinks the view back into the day's cards.
4. **Light Formatting, Checkboxes, Tags & Inline Photos**:
   - **Formatting**: Supports bold (`**text**`), italic (`*text*`), bullet lists (`- item`), and **tappable checkboxes** (`- [ ] task` / `- [x] task` — tapping toggles the line directly in SQLite with light haptic feedback and updates `updated_at`).
   - **Optional Inline `#tags`**: Typing `#work` or `#gratitude` inside an entry automatically indexes the tag and renders it as a subtle tappable pill (tapping opens Search filtered to that tag). Zero UI clutter if you never type `#tags`.
   - **Inline Photos**: Aspect-preserving rounded (`14dp`) thumbnails inside cards and open threads. Tapping opens a full-screen pinch-to-zoom lightbox. Adding photos supports **Gallery** or **Camera** with optional crop (`original`, `1:1`, `4:3`, `16:9`).
5. **Minimal Compose Bar & Quick Format Strip**:
   - Above-keyboard format strip appears when the compose bar is focused, containing **only 5 quick actions**: `Bold`, `Italic`, `Bullet`, `Checklist`, `Photo`.
   - Expressive Send button (activated when text or staged photo is non-empty).
6. **Moment & Entry Interactions**:
   - **Card Long-Press**: `Open & add to moment`, `Copy moment text`, `Delete moment` (with 4-second **Undo** SnackBar).
   - **Inside `MomentDetailScreen`**: Long-press any thought for `Star / Unstar`, `Edit` (preserving original `created_at`), `Copy`, `Select multiple` (ID-based multi-select: `Select All`, `Star`, `Copy`, `Delete`), or `Delete` with Undo.
7. **Day Completion Ritual**:
   - Tapping `Finish` dismisses the keyboard, fires the dual haptic pulse, sets `is_completed = true` and `completed_at` in `journal_days`, and plays a cheerful ~2s kinetic Breeze celebration overlay (spring-scaled badge + gentle particle burst, tap anywhere to dismiss early). Re-tapping `Done` lets the user unmark completion if needed.

### 4.3 Calendar (`CalendarScreen`)
- Clean month grid with expressive rounded day tiles:
  - Subtle dot/fill for logged days, glowing ring/badge for completed (`DONE`) days, and optional tiny weather mood indicator.
  - **Fast Year/Month Jumper**: Tapping the `December 2026` header opens a compact Year/Month picker sheet so jumping across 500+ days (e.g., 16 months back) takes two taps instead of endless swiping.
- **Selected Day Preview Card** below the calendar: shows entry count, mood, first entry snippet, and `Open Day` / `Start Entry` CTA, plus a `Breeze Back` random memory button.

### 4.4 Unified Search & Discovery (`SearchScreen`)
Designed to stay effortless even at 500–5,000+ days:
- **Instant Offline FTS5 Search Bar**: Queries `entries_fts` using SQLite FTS5 prefix/BM25 matching as you type (<10ms).
- **Composable Filter Chips** (horizontal row beneath search bar; combine freely or leave off):
  - `Photos` — entries that have attached photos.
  - `Starred` — starred/favorite entries.
  - `Time Range` — quick sheet/chips for *This Month*, *Last 3 Months*, *This Year*, or picking a specific Year/Month.
  - `Mood` — filter by weather mood (`Sunny`, `Breezy`, `Calm`, `Cloudy`, `Rainy`).
  - `#Tags` — chip appears **only** if at least one `#tag` exists in `entry_tags`.
- **Sort Toggle**: `Most Relevant` (when query is non-empty, BM25 rank), `Newest First`, `Oldest First`.
- **Result Cards**: Show date badge, `h:mm a`, highlighted matching snippet, optional mood/star badge, and photo thumbnail if present. Tapping opens `StreamScreen` at that exact day and scrolls straight to the matched entry.

### 4.5 Streaks & Stats (`StatsScreen`)
All metrics are computed directly via indexed SQL queries on `journal_days`, `journal_entries`, and `entry_media`:
- **Streak Summary**: Current Streak, Longest Streak, Total Active Days, Completion Rate (`completedDays / activeDays`).
- **Volume Totals**: Total Entries, Total Words, Total Photos.
- **Activity Heatmap**: Scrollable multi-month / year contribution grid shaded by entry/word intensity (tapping a cell previews or jumps to that day).
- **When You Write (Time-of-Day Rhythm)**: 4-bucket distribution chart (`Morning 5–11`, `Afternoon 12–16`, `Evening 17–21`, `Night 22–4`).
- **Writing Trend**: Weekly or monthly entries/words bar chart.
- **Mood Distribution**: Shown only when the user has logged at least one mood.

### 4.6 Settings (`SettingsScreen`)
- **Capture**: `Launch straight to Today's Stream` toggle.
- **Appearance**: Palette (`Morning Breeze`, `Meadow`, `Peach Sky`, `Dynamic Color`), Theme Mode (`System`, `Light`, `Dark`), `Reduced Motion` toggle.
- **Data & Portability**:
  - `Export Breeze Backup (.breeze.zip)`
  - `Import Breeze Backup (.breeze.zip)` (Merge or Replace)
  - `Export Readable Markdown (.zip)`
- **Optional Local Reminder** *(Phase 4)*: On-device daily reminder notification at a chosen time (uses local alarm/notification scheduling only; zero network).

---

## 5. Local Database Schema (SQLite + FTS5)

- **Engine**: **`sqflite`** (Android/iOS) + **`sqflite_common_ffi`** (desktop/tests) in **WAL mode** (`PRAGMA journal_mode = WAL;` via `rawQuery` + `PRAGMA foreign_keys = ON;`), with automatic **FTS5 → FTS4 → `LIKE` fallback** and zero build-time binary downloads or `build_runner` codegen overhead.
- **Database Path**: `<appDocuments>/breeze.sqlite`
- **Media Directory**: `<appDocuments>/media/YYYY/MM/<uuid>.jpg` (stored as relative path `media/YYYY/MM/<uuid>.jpg` in `entry_media` so backups remain path-independent across devices).

### Tables & Virtual Index

```sql
-- 1. One row per calendar day that has at least one entry (or explicit completion/mood)
CREATE TABLE journal_days (
  day_key       TEXT PRIMARY KEY,        -- 'YYYY-MM-DD'
  mood          TEXT NULL,               -- 'sunny' | 'breezy' | 'calm' | 'cloudy' | 'rainy' | NULL
  banner_path   TEXT NULL,               -- optional 'media/banners/YYYY/MM/<uuid>.jpg'
  is_completed  INTEGER NOT NULL DEFAULT 0, -- 0 or 1
  completed_at  INTEGER NULL,            -- UTC epoch ms
  entry_count   INTEGER NOT NULL DEFAULT 0,
  word_count    INTEGER NOT NULL DEFAULT 0,
  updated_at    INTEGER NOT NULL         -- UTC epoch ms
);

-- 2. One row per individual thought (grouped into expandable Moment Cards by block_id)
CREATE TABLE journal_entries (
  id            TEXT PRIMARY KEY,        -- UUID v4
  day_key       TEXT NOT NULL REFERENCES journal_days(day_key) ON DELETE CASCADE,
  block_id      TEXT NOT NULL DEFAULT '', -- Moment Card cluster ID
  body          TEXT NOT NULL,           -- Markdown-light body text (may be empty if photo-only)
  word_count    INTEGER NOT NULL DEFAULT 0,
  is_starred    INTEGER NOT NULL DEFAULT 0, -- 0 or 1
  has_media     INTEGER NOT NULL DEFAULT 0, -- 0 or 1 (denormalized for fast filter)
  created_at    INTEGER NOT NULL,        -- UTC epoch ms (preserved on edits)
  updated_at    INTEGER NOT NULL         -- UTC epoch ms
);

-- 3. Local photo attachments linked to entries
CREATE TABLE entry_media (
  id            TEXT PRIMARY KEY,        -- UUID v4
  entry_id      TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
  day_key       TEXT NOT NULL REFERENCES journal_days(day_key) ON DELETE CASCADE,
  relative_path TEXT NOT NULL,           -- e.g. 'media/2026/12/a1b2c3d4.jpg'
  width         INTEGER NULL,
  height        INTEGER NULL,
  size_bytes    INTEGER NOT NULL,
  sort_order    INTEGER NOT NULL DEFAULT 0,
  created_at    INTEGER NOT NULL
);

-- 4. Automatically extracted inline #tags (e.g. 'work', 'gratitude')
CREATE TABLE entry_tags (
  entry_id      TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
  tag           TEXT NOT NULL,           -- lowercase normalized tag without '#'
  PRIMARY KEY (entry_id, tag)
);

-- 5. FTS5 full-text search index (external content or trigger-synced)
CREATE VIRTUAL TABLE entries_fts USING fts5(
  entry_id UNINDEXED,
  day_key UNINDEXED,
  body,
  tokenize = 'porter unicode61'
);
```

### Key Indexes
- `idx_entries_day_created ON journal_entries(day_key, created_at)` — chronological day stream loading.
- `idx_entries_created ON journal_entries(created_at DESC)` — time-of-day histograms and recent/chronological search sorts.
- `idx_entries_starred ON journal_entries(is_starred, created_at DESC) WHERE is_starred = 1` — instant Starred filter.
- `idx_media_entry ON entry_media(entry_id, sort_order)` and `idx_media_day ON entry_media(day_key)`.
- `idx_tags_tag ON entry_tags(tag, entry_id)`.

### Entity Relationship Diagram

```mermaid
erDiagram
    JOURNAL_DAYS ||--o{ JOURNAL_ENTRIES : "contains"
    JOURNAL_ENTRIES ||--o{ ENTRY_MEDIA : "attaches"
    JOURNAL_ENTRIES ||--o{ ENTRY_TAGS : "indexes"
    JOURNAL_ENTRIES ||--|| ENTRIES_FTS : "synced to"

    JOURNAL_DAYS {
        text day_key PK
        text mood
        int is_completed
        int completed_at
        int entry_count
        int word_count
        int updated_at
    }
    JOURNAL_ENTRIES {
        text id PK
        text day_key FK
        text body
        int word_count
        int is_starred
        int has_media
        int created_at
        int updated_at
    }
    ENTRY_MEDIA {
        text id PK
        text entry_id FK
        text day_key FK
        text relative_path
        int width
        int height
        int size_bytes
        int sort_order
    }
    ENTRY_TAGS {
        text entry_id FK
        text tag PK
    }
```

### Ghost Day Prevention & Integrity Rules
- **No Empty Day Rows**: Opening Today or any blank date in `StreamScreen` does **not** insert a `journal_days` row. A `journal_days` row is created inside the same database transaction as the first saved entry (or explicit mood/completion action).
- **Empty Day Cleanup**: Deleting the last entry of a day (when `mood IS NULL` and `is_completed == 0`) deletes the empty `journal_days` row automatically so calendar markers and streak math stay 100% accurate.
- **Media Cleanup**: Deleting an entry (after the Undo window expires) deletes its `entry_media` rows and unlinks the corresponding JPEG files from `<appDocs>/media/` if no other row references them.

---

## 6. Offline Backup, Restore & Export Format

### 6.1 Portable Breeze Backup (`.breeze.zip`)
A self-contained `.zip` archive saved via Android's system file picker / share sheet:

```text
breeze_backup_2026-12-14.breeze.zip
├── manifest.json          # App version, schemaVersion: 1, exportedAt, counts (days, entries, media)
├── breeze_backup.json     # Full serialized days, entries, media metadata, tags, and safe UI preferences
└── media/
    └── YYYY/MM/<uuid>.jpg # Original compressed photos referenced by relative_path
```

#### Import Modes
1. **Merge (Safe Default)**:
   - Runs inside a single database transaction.
   - Matches `journal_entries` by UUID `id`; existing entries are skipped (or updated only if `incoming.updated_at > existing.updated_at`), and `journal_days` metadata (`is_completed`, `mood`) merges without losing existing progress.
   - Copies missing `media/` files into `<appDocs>/media/`, recomputes `entry_count` / `word_count` aggregates, and rebuilds `entries_fts`.
2. **Replace All**:
   - Explicitly warns the user, clears existing database tables and local `media/`, imports the archive contents inside a transaction, restores `media/`, and rebuilds `entries_fts`.

### 6.2 Readable Markdown Export (`.zip`)
- Generates `<YYYY-MM-DD>.md` files grouped inside `Journal/YYYY-MM-DD.md` along with `media/` relative image links (`![photo](../media/YYYY/MM/<uuid>.jpg)`), YAML frontmatter (`date`, `mood`, `completed`), and `**h:mm a**` time headers matching the 10-minute visual grouping.
- Provided purely as a human-readable archival/portability export (no runtime `.md` parsing).

---

## 7. File Length, Modularity & Scalability Constraints

### 7.1 Codebase Modularity Guardrails (Preventing Re-Bloat)
- **Target file size**: `<= 450 lines` per hand-written `.dart` file.
- **Soft cap**: `600 lines` (comfortably under the 800-line / ~45 KB single-read ceiling). Any file approaching 600 lines must be split into focused widgets, controllers, or repository helpers before growing further.
- **Exemptions**: Generated files (`*.g.dart`, `*.freezed.dart`) and static localization/asset tables.
- **Feature-First Directory Structure**:

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/          # Palettes, typography, expressive shape & motion tokens
│   ├── widgets/        # Reusable expressive cards, pills, celebration overlay
│   └── utils/          # Date keys, word counting, inline #tag parser, haptics
├── data/
│   ├── db/             # sqlite3 database, tables, FTS5 setup, migrations
│   ├── repositories/   # JournalRepository, StatsRepository, SearchRepository
│   └── media/          # Local image picking, compression, safe orphan cleanup
└── features/
    ├── hub/            # HubScreen, StreakHeroCard, TodayCtaCard, MemoryCards
    ├── stream/         # StreamScreen, GroupedBubbleList, ComposeBar, MoodPill
    ├── calendar/       # CalendarScreen, MonthGrid, YearMonthJumperSheet
    ├── search/         # SearchScreen, FtsFilterBar, ResultCard
    ├── stats/          # StatsScreen, ActivityHeatmap, TimeOfDayChart, MoodChart
    ├── settings/       # SettingsScreen, PalettePicker
    └── backup/         # BreezeZipExporter, BreezeZipImporter, MarkdownExporter
```

### 7.2 Data, UI & Media Scalability Constraints
- **Entry Text Length**: **No artificial character limit** on journal entries. Multi-paragraph thoughts render cleanly inside virtualized `ListView.builder` streams (only visible entries are laid out, keeping 500+ day histories and long days at 60–120fps).
- **Photo Size & Storage Budget**: Attached photos are resized to a max long edge of `1920px` and compressed to JPEG quality `85` upon import into `<appDocs>/media/`. This keeps typical photos around `150–400 KB`, ensuring 500 days with photos stay compact and `.breeze.zip` backups remain fast.
- **Spec Document (`BREEZE_SPEC.md`)**: No hard line limit; kept concise, scannable, and updated only when architecture or UX contracts change.

---

## 8. Phased Implementation Roadmap

| Phase | Scope | Verification Goal |
|---|---|---|
| **Phase 1: Core Foundation & Writing Stream** | Flutter scaffold (no `INTERNET` permission), SQLite + FTS5 schema, Morning Breeze M3 Expressive theme + spring motion tokens, `StreamScreen` (10-min visual grouping, light formatting, tappable checkboxes, inline photos, optional mood pill, ID-based multi-select, Day Completion ritual). | Create/edit/delete entries, toggle checkboxes, attach photos, complete day with haptics & celebration, verify zero ghost rows on empty exit. |
| **Phase 2: Hub, Calendar & Instant Search** | `HubScreen` (Streak Hero, 7-day rhythm, Today CTA, On This Day, Breeze Back), `CalendarScreen` (with fast Year/Month jumper), `SearchScreen` (FTS5 instant search + Photos/Starred/Time/Mood/`#Tag` chips + scroll-and-highlight deep link). | Benchmark/test FTS5 queries & calendar jumping on seeded 500-day dataset; verify exact-entry jump highlight. |
| **Phase 3: Streaks & Stats** | `StatsScreen` (streaks, totals, completion rate, tappable activity heatmap, time-of-day writing rhythm, weekly/monthly volume & mood breakdown). | Unit tests for streak continuity, midnight/timezone edge cases, and aggregate SQL accuracy. |
| **Phase 4: Portability, Launch Mode & Android Widget** | `.breeze.zip` Export/Import (Merge & Replace), readable Markdown `.zip` export, `Launch straight to Today` toggle, Android Home-Screen Widget & `breeze://today` Quick Shortcut, optional local reminder. | Round-trip export → wipe → import verification (text, timestamps, stars, moods, completions, and photos intact). |
