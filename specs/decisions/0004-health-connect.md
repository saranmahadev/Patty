# 0004 Health Connect

Status: planned (Phase 12). Direction decided by the owner: both read and write. Conflicts: the user always decides, nothing is merged or overwritten automatically.

## Principles
- Off by default, per data type, and read and write are separate switches.
- Health Connect is on the device, so no network permission is added. `INTERNET` stays forbidden.
- Imported data never replaces the user's own logs without the user choosing it. Pending items are never counted anywhere until accepted.
- Mood has no Health Connect equivalent and stays local.

## Data types
| Patty | Health Connect record | Notes |
|---|---|---|
| Weight, body fat | WeightRecord, BodyFatRecord | body fat is a separate record at the same time |
| Water | HydrationRecord | start at the log time, end one minute later |
| Sleep | SleepSessionRecord | start and end only; quality has no equivalent and stays local; stages ignored |
| Workout | ExerciseSessionRecord, DistanceRecord | type mapped (walking, running, cycling, swimming, yoga, stretching, strength, other); strength sets stay local |
| Food | NutritionRecord | energy, protein, carbs, fat, fibre, meal type, name |
| Height (read only, optional) | HeightRecord | offered once to fill the profile; the user confirms |

Not in scope: steps, heart rate and other signals, because Patty has no tracker for them.

## Writing (Patty to Health Connect)
- Only the user's own logs are written, never imported ones, so nothing echoes back.
- The Health Connect `clientRecordId` is the Patty log id, so a write is idempotent. An edit bumps `clientRecordVersion`. Moving a log to Trash deletes the record; restoring writes it again.
- Writes happen on app open, after a log is saved (best effort) and on "Sync now". A log is considered pending when it was created or edited after its last write.
- Permanent delete only follows Trash, and sync runs before the 30-day purge, so records are not orphaned in practice.

## Reading (Health Connect to Patty)
- Incremental, using Health Connect change tokens per record type. The first read covers the last 30 days (the default Health Connect limit). Older history needs the extra `READ_HEALTH_DATA_HISTORY` permission, offered as a separate opt-in.
- Records written by Patty are skipped (matched by data origin and client record id).
- Nothing is saved as a log automatically. New records go to an **Incoming** inbox, each shown with its source app, time and values.
- Each incoming item can be **Accepted** (becomes a Patty log marked "from Health Connect", with the source app), **Skipped** (remembered, never offered again) or, when it looks like a duplicate, resolved as below.
- If a record is deleted in Health Connect later, the Patty log is left alone: the user's data is only removed by the user.

## Duplicates: the user decides
A possible duplicate is an incoming record that matches an existing log of the same type:
- weight: within 10 minutes; water: same minute and amount; sleep: overlapping by more than half; workout: overlapping by more than half; food: within 5 minutes and the same energy.

It is shown side by side with the existing log and offers three choices:
1. **Keep mine** (the incoming one is skipped and remembered).
2. **Use theirs** (my log goes to Trash, recoverable for 30 days, and theirs is added).
3. **Keep both.**

No rule decides this on its own. Optional standing choices, set by the user per data type and per source app: **Ask each time** (the default), **Always accept** or **Always skip**. They are listed in Settings and can be cleared.

## Presentation
- **Today:** a quiet row "n new from Health Connect" only while something is waiting, opening the inbox. Nothing is shown otherwise.
- **History and journal:** accepted items carry a small "from <app>" label.
- **Progress and goals:** include accepted items only.
- **Settings, Health Connect:** availability, a read and a write switch per type, source-app rules, last sync, Sync now, Review incoming, Disconnect (with the choice to keep or remove imported logs).
- If Health Connect is not available (Android 13 or older without the app), the screen says so and the rest of Patty is unaffected.

## Platform work
- `minSdk` 26. A plugin behind a `HealthStore` seam (the Flutter `health` package to start; replaceable by a thin Kotlin channel if it proves too heavy). The reason is recorded in `02-architecture.md` when added.
- Per-type permissions in the manifest; the manifest and APK permission checks allow exactly these `android.permission.health.*` entries and nothing else.
- A `<queries>` entry for the Health Connect app.
- A privacy-rationale activity (`ACTION_SHOW_PERMISSIONS_RATIONALE`) and the Android 14 permission-usage entry, saying what is read and written and that nothing leaves the phone.
- No background sync (it needs an extra permission); sync runs in the foreground.

## Data model (schema 3, additive)
- `log.source` (`patty` or `healthconnect`), `log.external_id`, `log.external_origin` (source app package), `log.hc_written_ms` (last write).
- `hc_inbox` (id, type, external_id, origin, payload JSON, start and end time, status `pending` or `skipped` or `accepted`, `duplicate_of` log id).
- Change tokens and standing rules live in settings. All of it travels in backups; old backups still restore. Delete all data clears it.

## Slices and estimate (about 9 to 11 working days)
1. Spec, permission allow-list, manifest entries (0.5 day).
2. Schema 3 and repository changes (1).
3. Pure mapper and duplicate detector with tests (1.5).
4. `HealthStore` seam, fake, write path (1.5).
5. Read path, inbox, duplicate resolution (2).
6. UI: Settings screen, rationale activity, Incoming screen, Today row, labels (2).
7. Backup, CSV, delete all, disconnect (0.5).
8. Device pass on Android 14 or newer, then Android 13 with the app installed (1 to 2).

## Decided by the owner
- No import of history older than 30 days.
- No height import.
- A log is written to Health Connect automatically right after it is saved.

## Implementation notes
- A thin Kotlin channel over `androidx.health.connect:connect-client` instead of a general plugin: the channel needs client record ids and per-record delete, which keeps the plugin list short.
- Reads use a time window (last 30 days) and are de-duplicated by Health Connect record id, instead of change tokens.
- A weigh-in's body fat and a workout's distance travel inside the same logical record.
