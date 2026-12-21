# Breeze

A cheerful, **100% offline** daily micro-journal built with Flutter (Android & Windows).

Breeze pairs zero-friction, chat-like thought capture with a local SQLite + FTS5 database, expandable 10-minute Moment Cards, expressive Material 3 motion, and portable offline backups — with no accounts, no cloud sync, and no tracking.

## Screenshots

<p align="center">
  <img src="docs/screenshots/hub.jpg" width="230" alt="Today Hub with streak card, Breeze Back, and Pip mascot" />
  <img src="docs/screenshots/stream.jpg" width="230" alt="Today Stream with DayHeroHeader and expandable Moment Card" />
  <img src="docs/screenshots/calendar.jpg" width="230" alt="Calendar view with weather mood indicators and day preview" />
</p>
<p align="center">
  <img src="docs/screenshots/stats.jpg" width="230" alt="Stats view with writing-time rhythm and mood distribution" />
  <img src="docs/screenshots/themes.jpg" width="230" alt="Settings appearance screen showing five curated color palettes" />
</p>

## Features

- **Offline-first & private by design** — All entries and photos stay on your device. The release `AndroidManifest.xml` requests **no `INTERNET` permission** (only Flutter's debug/profile manifests declare it for dev tooling).
- **Zero-friction Today Stream** — Rapid thoughts sent within 10 minutes group into a single expandable **Moment Card**; tap any card to open a calm, bubble-free editorial thread.
- **Today Hub, Calendar, Timeline & Stats** — Streak hero card, 7-day rhythm strip, *On This Day* & *Breeze Back* memory cards, paginated vertical Timeline, month calendar grid, activity heatmap, mood breakdown, and writing-time rhythm charts.
- **Instant full-text search** — Local SQLite FTS5 indexing across entries with tag/mood/date filters and deep-linking straight to the matching entry.
- **Curated Material 3 Expressive themes** — `Morning Breeze`, `Meadow`, `Peach Sky`, `Sakura Wind`, and Android 12+ `Dynamic Color`, each with light & dark modes, bundled offline variable fonts, spring motion, and reduced-motion support.
- **Pip the wind bird** — Reactive vector mascot across the shell, headers, empty states, and celebrations.
- **Portable backups** — Offline `.breeze.zip` backup/restore and human-readable Markdown `.zip` export.
- **Android integrations** — Home-screen widget (`breeze://today`), launcher shortcut, and local daily reminder notifications.

## Project Structure

```text
lib/
├── core/       # Themes, palettes, motion tokens, shared widgets (Pip, sky backdrop)
├── data/       # SQLite/FTS5 database, models, Riverpod providers, repositories
└── features/   # hub, stream, timeline, calendar, stats, search, settings, backup, shell, system
android/        # Android app, widget provider, reminder & boot receivers
windows/        # Windows desktop runner
assets/fonts/   # Offline bundled Bricolage Grotesque & Hanken Grotesk variable fonts
test/           # Unit & widget tests
```

See [BREEZE_SPEC.md](BREEZE_SPEC.md) and [DESIGN.md](DESIGN.md) for architecture and design details.

## Getting Started

### Prerequisites

- Flutter SDK (Dart `^3.12.2`)
- Android SDK (for Android builds) or Visual Studio desktop C++ toolchain (for Windows builds)

### Run & Test

```bash
flutter pub get
flutter run          # Run on a connected Android device or Windows desktop
flutter test         # Run unit and widget tests
flutter analyze      # Run static analysis
```

### Build

```bash
flutter build apk --release
flutter build windows --release
```

> **Note for release Android builds:** `android/app/build.gradle.kts` currently uses debug signing and the placeholder `applicationId` (`com.breeze.breeze`). Configure your own application ID and signing config before publishing APKs (keep `key.properties` and `.jks`/`.keystore` files out of git).

## License

- **Code:** [MIT License](LICENSE)
- **Bundled Fonts (`assets/fonts/`):** Licensed under the [SIL Open Font License, Version 1.1](assets/fonts/OFL.txt):
  - **Bricolage Grotesque** — Copyright 2022 The Bricolage Grotesque Project Authors (`https://github.com/ateliertriay/bricolage`)
  - **Hanken Grotesk** — Copyright 2021 The Hanken Grotesk Project Authors (`https://github.com/marcologous/hanken-grotesk`)
