# Architecture

Flutter, Android first. Clean layering, kept small.

```
lib/
  core/theme    tokens and ThemeData
  core/db       Drift database, tables, migrations
  domain/       pure calculations (no Flutter, no I/O)
  features/*    UI + state per feature
```

- **Presentation:** widgets per feature; state held with Flutter built-ins (`ValueNotifier`, `StreamBuilder`) over Drift streams.
- **Domain:** `calc.dart` and later pure rules (goals, streaks, insights).
- **Data:** Drift/SQLite on device. No network code.

## Dependencies (kept minimal)
| Package | Why |
|---|---|
| drift, drift_dev, build_runner | typed SQLite with migrations and streams |
| sqlite3_flutter_libs | bundled SQLite |
| path_provider, path | database location |
| intl | dates and number formatting |
| material_ui | Material components (`flutter/material.dart` is deprecated) |

Not used on purpose: state-management frameworks, analytics, networking, Firebase. Revisit when a feature needs one and record why here.

## Decisions pending
Encryption (Phase 7), food dataset (Phase 4), licence. See `decisions/`.
