# LifeLog

[简体中文](README.md) | English

An **offline-first** Android life-management app built with Flutter: track event intervals, manage shopping lists, and follow product price history. In V1.0 everything lives in a local SQLite database — no account, network, or cloud backend required.

---

## Features

| Module | What it does |
|---|---|
| **Events** | Custom events (10 icons / 6 colors), one-tap Record, backfill and edit past records, human-readable time intervals (minutes / hours / days / weeks / months), detail statistics and average interval, automatic fallback to the previous record when the newest is deleted |
| **Shopping** | Multiple lists, archive and restore, item CRUD, To Buy / Done grouping, live quantity and spend summaries (unit price × quantity), link an item to an existing Product profile or create one from the item |
| **Prices** | Product profiles with optional local image, price record CRUD, specification-grouped statistics (latest / highest / lowest / average / change), `fl_chart` line chart (30 days / 3 months / 6 months / 1 year / All), full history list |
| **Settings** | English / Chinese, System / Light / Dark, Classic / Warm orange theme style, default currency, confirmation dialogs before destructive actions |

### Manual, idempotent module linkage

Once a shopping item is marked Done and has an actual unit price, you can manually confirm syncing that price into the linked product's history. Linked records carry `source_shopping_item_id` with a unique index: repeating the sync updates the existing record instead of creating a duplicate, and manually added price records are never overwritten. Editing a Product's name or image never rewrites a completed shopping item's snapshot, and deleting a list leaves Product profiles and price history intact.

### Warm orange theme

An orthogonal theme-style dimension sits alongside the existing light/dark mode, with all colors centralized in `AppDesignTokens` (`ThemeExtension`). Classic remains the default; switching is instant and persisted. Each module's empty state shows a matching illustration.

| Events | Shopping | Prices |
| :---: | :---: | :---: |
| ![Events](design_preview/warm_events.png) | ![Shopping](design_preview/warm_shopping.png) | ![Prices](design_preview/warm_prices.png) |

See [design_preview/warm_design_system.html](design_preview/warm_design_system.html) for the full design specification and color tokens.

---

## Tech Stack

- **Flutter** 3.50 / **Dart** 3.14 (`material_ui` / `cupertino_ui`)
- **State & navigation**: `flutter_riverpod` + `go_router` (`StatefulShellRoute.indexedStack`, independent navigation stack per tab)
- **Local persistence**: `drift` 2.36 + `sqlite3_flutter_libs`, 6 tables (`events`, `event_records`, `shopping_lists`, `shopping_items`, `products`, `price_records`), with indexes, foreign keys, `PRAGMA foreign_keys = ON`, and migrations
- **Precision**: money as integer minor units (`*_minor`) with a per-record currency snapshot so different currencies are never mixed; quantities as `Decimal` strings; absolute instants as UTC epoch milliseconds; `record_date` as local `YYYY-MM-DD`
- **Charts & images**: `fl_chart` 1.3.2, `image_picker`
- **Utilities**: `intl`, `decimal`, `uuid`, `shared_preferences`

---

## Project Layout

```text
lib/
├── app/                      # Bootstrap, router, themes, design tokens
│   ├── app.dart
│   ├── bootstrap.dart
│   ├── design_tokens.dart
│   ├── router.dart
│   └── theme.dart
├── core/
│   ├── database/             # Tables, AppDatabase, DAOs (and .g.dart)
│   ├── l10n/                 # English / Chinese strings
│   ├── providers/            # Database, settings, ticker, repository providers
│   ├── utils/                # Money, intervals, statistics, icons
│   └── widgets/              # Empty state, confirm dialog, error view
├── data/repositories/        # Event / Shopping / Price repositories
└── features/                 # Feature-first: events / shopping / prices / settings
    └── <feature>/{presentation/pages,presentation/widgets,providers}
assets/illustrations/         # Three Warm-theme empty-state illustrations
design_preview/               # Design spec page and preview screenshots
test/
├── app/                      # Widget flow tests and golden images
├── core/                     # Statistics and money unit tests
└── db/                       # In-memory SQLite data-layer and boundary regression tests
```

---

## Getting Started

### Prerequisites

- Flutter SDK (3.50+, Dart >= 3.10)
- Android SDK (minSdk 24 / targetSdk 36)
- JDK 17
- An Android device or emulator (widget tests also run on the host machine)

### Run & verify

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

On some networks, the SQLite prebuilt native library is fetched through the `hooks` mirror configured in `pubspec.yaml`, with its official SHA-256 verified. If that mirror is unavailable, remove the `hooks` block to use the upstream release URL instead.

### Build an APK

```bash
# Split by ABI — arm64-v8a is recommended for modern devices
flutter build apk --debug --split-per-abi

# Universal APK (armeabi-v7a / arm64-v8a / x86_64)
flutter build apk --debug
```

Output goes to `build/app/outputs/flutter-apk/`. Debug builds use the standard Android debug key and can be installed directly; for release builds, configure your own keystore (signing files are excluded by `.gitignore`).

---

## Tests

All **78 tests pass**, `flutter analyze` reports no issues, and golden baselines are stable:

- Core logic: time intervals, money parsing/formatting, all three statistics modules (specification isolation, currency isolation, single-point / zero / empty values)
- Data layer: in-memory SQLite covering CRUD, cascades and soft deletes, persistence across reopen, unique index guarding duplicate linkage
- Phase 5 boundary regressions: stable ordering for same-day / same-instant records, UTC absolute time, product edits preserving item snapshots, archived read-only lists, Latest Price fallback after deletion, no cross-spec or cross-currency comparisons
- Widget flows and goldens: end-to-end flows for all three modules, settings switches, Warm theme rendering

---

## Out of Scope for V1.0

Explicitly excluded or deferred per the PRD: accounts and cloud sync, automatic price scraping and barcodes, drag-and-drop reordering and bulk completion, unit-price conversion, notifications, data export/backup, and iOS builds. There are no placeholder buttons pretending to implement these.

---

## Notes

Product naming, copy, and the Warm palette follow the LifeLog PRD; the Warm theme uses three bundled local illustrations for empty states. No open-source license has been specified yet.
