# Architecture

Flutter, Android first. Layout and discipline follow the sibling project Moment. See `docs/ARCHITECTURE.md` for the code map.

```
lib/
  app/        start-up wiring (AppDeps), PattyApp
  shell/      the five-destination shell
  design/     PattyTokens (ThemeExtension), theme, shared widgets
  data/       tables, AppDatabase, LogRepository, key store, encrypted opener
  domain/     Log, Calc, DaySummary, Units (pure, no Flutter)
  settings/   AppSettings (JSON), preferences and targets
  <feature>/  today, water, weight, mood, ... one folder each
```

State is held with Flutter built-ins (`StreamBuilder` over Drift streams, `ListenableBuilder` over `AppSettings`). Dependencies are passed through constructors (`AppDeps`), with interfaces ("seams") and fakes for anything device-facing.

## Dependencies
| Package | Why |
|---|---|
| drift, drift_dev, build_runner | typed SQLite, migrations, streams |
| sqlite3 (+ `hooks: user_defines: sqlite3: source: sqlite3mc`) | SQLite3 Multiple Ciphers: encrypted database. Do not add sqlite3_flutter_libs beside it |
| flutter_secure_storage | database key and PIN hash in the Keystore |
| uuid | log ids |
| path, path_provider | file locations |
| intl | date and number formatting |
| material_ui | Material widgets (`flutter/material.dart` is deprecated in this Flutter) |
| crypto, cryptography | backup checksums and passphrase-protected backups (Phase 7) |
| archive | ZIP backup (Phase 7) |
| share_plus, file_selector | hand a backup to the user; pick one to restore (Phase 7) |
| local_auth | biometric unlock (Phase 7) |
| flutter_local_notifications, timezone, flutter_timezone | optional reminders (Phase 8) |
| image_picker | take a photo or choose one through the system camera and gallery apps, so Patty needs no camera permission (Phase 11) |
| image | resize, thumbnail and re-encode photos in pure Dart, which also drops EXIF and location data (Phase 11) |
| androidx.health.connect:connect-client (Android, Kotlin) | the optional Health Connect exchange (Phase 12). Used only from `HealthConnectChannel.kt`; it needs no network and is inert until the user switches a type on |
| kotlinx-coroutines-android (Android) | the suspend calls of the Health Connect client |

| RemoteViews and `AppWidgetProvider` (Android framework, Kotlin) | the four home screen widgets (Phase 13). No package: `WidgetChannel.kt`, `Widgets.kt` and `WidgetActionReceiver.kt` draw a snapshot string written by Dart. See `decisions/0008-home-widgets.md` |

Dev: flutter_lints, fake_async.

Not used on purpose: state-management frameworks, analytics, networking, Firebase.

## Decisions pending
Food dataset (Phase 4), licence. See `decisions/`.
