# How Patty is built

A map of the code, modelled on Moment's layout. The *why* is in `specs/`; the process is in `PROCESS.md`.

```
 main.dart ─ key store, encrypted database, settings
     │
 PattyApp ── ThemeMode from AppSettings
     │
 AppShell ── Today · Progress · History · Goals · Settings
     │
 screens ──► LogRepository ──► Drift (AppDatabase, SQLite3 Multiple Ciphers)
         ──► AppSettings (JSON file)
         ──► seams (lock, reminders, backup files): interface + fake in test/
```

| Layer | Where | Owns |
|---|---|---|
| Domain | `lib/domain/` | `Log` (sealed: water, weight, measurement, mood, sleep, workout, food), `Calc` (pure formulas), `DaySummary`, `Units`. `Log.localDay` is the time plus the offset it was made in, so travel never moves a log. |
| Data | `lib/data/` | `AppDatabase` (tables, additive migrations), `LogRepository` (the only way screens read and write logs), `KeyStore` and `openEncryptedDatabase`. |
| Design | `lib/design/` | `PattyTokens` (ThemeExtension, light and dark), `pattyTheme`, shared widgets. |
| Settings | `lib/settings/` | `AppSettings`: units, targets, theme, dashboard, reminders. |
| App | `lib/app/`, `lib/shell/` | Start-up wiring (`AppDeps`), the shell. |
| Features | `lib/today/`, `lib/water/`, ... | One folder per feature: screens and sheets taking their dependencies in the constructor. |

## Storage

`log` (id UUID, type, `created_at_ms` UTC, `tz_offset_minutes`, `local_day`, `edited_at_ms`, `deleted_at_ms`) plus one detail table per type (`water_log`, `weight_log`, ...) cascading on delete. Soft delete goes to Trash and is purged after 30 days. Catalogues (`food`, `recipe`, `exercise`, `workout_template`) and planners (`goal`, `habit`, `habit_day`) have their own tables. Goals store only a target and a baseline; current value is computed from logs.

## Tests

| Where | What |
|---|---|
| `test/domain`, `test/data`, `test/settings` | Pure and repository tests on an in-memory database |
| `test/data/secure_database_test.dart` | Real file: unreadable without the key, wrong key fails |
| `test/<feature>` | Widget tests through the real app (`test/support/app_harness.dart`) |
| `test/tool` | Manifest guard |

Widget tests that touch the database do real async work inside `tester.runAsync` (`AppHarness.run`) and close the database after `pump(1ms)`.
