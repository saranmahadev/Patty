# Roadmap

Built like Moment: each phase is a release (0.N.0) with an exit gate, built test-first (see [PROCESS.md](PROCESS.md)).

Nine phases. A phase is done when every criterion in its specs is `done` and the gate in [PROCESS.md](PROCESS.md) passes. Finished phases are tagged `phase-N`.

Legend: `[x]` done, `[ ]` todo.

## Phase 0: Foundation
**Release 0.1.0. Exit gate:** Builds; encrypted database opens only with its key.

- [x] Flutter project (Android), Drift on encrypted SQLite (SQLite3 Multiple Ciphers), Moment-style layout
- [x] Quiet Precision theme, light and dark, fonts bundled
- [x] Five-tab shell
- [x] Pure calculation library with tests
- [x] `specs/`, README, ROADMAP, PROCESS, CLAUDE
- [x] Debug APK builds

## Phase 1: Moments and Today
**Release 0.2.0. Exit gate:** Log water from Today and see it on the timeline; delete with undo.

- [x] `log` table plus typed detail tables; repository with injected clock and ids
- [x] Settings (units, targets, theme, dashboard)
- [x] Fast-capture row with one tap per tracker (trackers join as they are built)
- [x] Today timeline with daily totals, tap to edit or delete, undo from Trash
- [?] Today screen matching the design, light and dark (needs a visual check)

## Phase 2: Water, Weight and Mood
**Release 0.3.0. Exit gate:** Water, weight and mood logged, edited and charted over every time filter.

- [x] One-tap water, custom quantity, edit and delete (daily target in settings)
- [x] Weigh-in from Today, BMI, 7-day average, measurements
- [x] Five-level mood with energy, stress and a note
- [x] Simple charts and time filters (7d, 30d, 90d, 6m, 1y, all, custom)

## Phase 3: Sleep and Workouts
**Release 0.4.0. Exit gate:** A walk in two taps; a strength session with sets; log last night's sleep.

- [x] One-entry sleep log, log last night, consistency
- [x] Quick cardio (a walk in two taps) with calculated pace
- [x] Strength sets, templates, repeat last workout
- [x] Exercise library

## Phase 4: Nutrition
**Release 0.5.0. Exit gate:** Log the same breakfast in two taps; a recipe logged per serving.

- [x] Offline food database, custom foods, favourites, recents
- [x] Meals by type, repeat a previous meal
- [x] Recipes with automatic per-serving nutrition
- [x] Daily totals against targets

## Phase 5: Goals and Habits
**Release 0.6.0. Exit gate:** A goal and a habit update from logs; streaks skip-aware.

- [x] Target, daily, weekly and consistency goals, progress from logs
- [x] Pause, resume, complete, goal history
- [x] Habits with calendar, skip, undo
- [x] Skip-aware streaks and completion rates

## Phase 6: History and Insights
**Release 0.7.0. Exit gate:** Any day opens as a full journal; insights worded as patterns.

- [x] Unified calendar and day journal
- [x] Per-tracker progress views
- [x] Cross-tracker observations (worded as patterns, not causes)

## Phase 7: Data ownership
**Release 0.8.0. Exit gate:** Backup restores everything on a fresh install; app lock works.

- [x] JSON backup and restore with schema version and checksum
- [x] CSV export, ZIP package
- [x] Delete a record, delete everything
- [x] App lock with biometrics, encrypted database

## Phase 8: Polish and release
**Release 0.9.0. Exit gate:** All spec screens reachable in light and dark; release build.

- [x] Optional reminders, off by default
- [x] Metric and imperial units
- [x] Customisable dashboard
- [x] Accessibility pass, release build
- [x] Optional Health Connect: decided out of 1.0 (`specs/decisions/0004-health-connect.md`); Settings explains why

## Release 1.0 (beta)
**Status:** `v1.0.0-rc.1` is published as a debug-signed beta. Nothing ships again until the owner says so.

- [x] MIT licence
- [x] GitHub Actions builds and publishes the APK
- [ ] Release workflow made manual-only and CI limited to pull requests, to spend Actions minutes wisely (waiting for approval)

## Phase 9: Identity and first run
**Exit gate:** a new install is set up through a step-by-step flow and lands on Today with real starting data. The icon is approved by the owner before the rest is built.

- [x] App icon: orbit mark (six tracker dots around a leaf), chosen by the owner; adaptive with themed monochrome layer, plus a notification icon (`specs/design/icon`)
- [x] Splash screen in Warm Ivory (dark variant too) with the mark
- [x] Onboarding as a step process, not skippable (back allowed, resumes after the app is closed): welcome, about you (units, height, current weight), your aim, what to track, starter habits and goals, reminders with notification and battery steps, ready with a first log
- [x] "I already have a backup" on the first screen restores and finishes setup
- [x] Onboarding creates the first weight log, the starting goal baseline, dashboard tiles, starter habits and reminders from the answers
- [x] Can be re-run from Settings without deleting data

## Phase 10: Reminders 2.0 and reliability
**Exit gate:** reminders are configurable per time and weekday, can act from the notification, and Patty can explain and fix battery restrictions.

- [x] Several times per reminder, chosen weekdays, quiet hours, snooze, "not today"
- [x] Skip a reminder when the thing is already logged today (schedule a few days ahead and re-plan on log or app open; no exact alarms)
- [x] Notification actions that log without opening the app (for example Log 250 ml, one-tap mood)
- [x] One notification channel per reminder type
- [x] Battery: status row, a way to the phone's battery settings (the direct request was dropped for Google Play), guide for maker-specific auto-start pages, test reminder in one minute
- [ ] Device pass for delivery (cannot be verified in the container)

## Checkpoint: device testing and signing
- [ ] Walk every `[?]` item on a real phone
- [ ] Release signing with a real keystore
- [ ] Stable `v1.0.0`

## Phase 11: Photos (weight and food)
**Exit gate:** a progress photo on a weigh-in and a photo on a meal, encrypted, backed up and deleted with their log.

- [x] Schema v2: `attachment` table (additive migration), also carrying what Health Connect needs
- [x] Capture through the system camera or gallery, no camera permission
- [x] Encrypted app-private files, location data stripped, resized, thumbnails
- [x] Trash and the 30-day purge cover photos; ZIP backup and restore include them
- [x] Progress-photo strip and before/after comparison; meal photo in the diary
- [x] Decision recorded: photo attachments are allowed, camera calorie scanning stays excluded

## Phase 12: Health Connect
**Exit gate:** opt-in read and write of weight, body fat, water, sleep, workouts and food, with the user deciding every conflict, and no `INTERNET`. Full plan: `specs/decisions/0004-health-connect.md`; criteria: `specs/features/health-connect.md`.

- [x] Spec, permission allow-list and manifest entries
- [x] Schema 3 (source and external id on logs, `hc_inbox`) with an additive migration
- [x] Pure mapper and duplicate detector
- [x] `HealthStore` seam with a fake; write path (idempotent, edits, Trash)
- [x] Read path (last 30 days, de-duplicated by record id); Incoming inbox; duplicate resolution (Keep mine, Use theirs, Keep both)
- [x] Settings screen, rationale screen, Today row, source labels
- [x] Backup, CSV, delete all, disconnect
- [ ] Device pass on Android 14 or newer and on Android 13 with the app installed

## Phase 13: Home screen widgets
**Exit gate:** Quick log, Water, Mood and Today widgets draw from the app's own data; water and mood log with the app closed. Decision: `specs/decisions/0008-home-widgets.md`; criteria: `specs/features/widgets.md`. A Fasting widget and timer were designed and dropped by the owner.

- [x] Snapshot of today's totals made in Dart, with units and targets; "Show numbers on widgets" switch
- [x] Publisher keeps it current (start, log changes, settings, resume) and survives store errors
- [x] One-tap water and mood in a short-lived background engine; Walk, Weigh and Mood open their sheet through a route
- [x] Four Android providers, layouts, light and dark colours equal to the tokens, no new permission
- [ ] Device pass: add the widgets, tap every button with the app closed, light and dark

## Not planned
- AI features (deferred by the owner; see `specs/decisions/0006-no-ai-for-now.md`)

## Decided
- Licence: MIT (`specs/decisions/0005-licence-and-releases.md`)
- Offline food dataset: `specs/decisions/0003-food-dataset.md`
- Database encryption: SQLite3 Multiple Ciphers, key in the Android Keystore

## Redesign (quick-log ring, check rings, Habits tab)
- [x] Plus button and ring on Today (QL-1..5)
- [x] Check ring habit status (HS-1..2)
- [x] Habits tab with year grid and Goals switch (NAV-1..2, GRID-1..8)
- [ ] Visual check against the proposal on a device (GRID-9)

## Redesign 2 (profile, trackers, habits week, Health Connect select all)
- [x] Habits week-first view (HW-1..7), device visual check open (HW-8)
- [x] Health Connect select all (HCA-1..4)
- [x] Name, photo and date of birth in onboarding and Settings, grouped Settings (PRO, ONB-22..26, SET, TDY)
- [x] Trackers hub with icon-only Insights and a signature layout per tracker (TRK-1..9)
- [ ] Device pass: PRO-5, TRK-10, HW-8
- [ ] Later: Body tabs (Weight, Measures, Photos), Nutrition meal sections with a day switcher, Sleep 7-night bars

## Google Play
- [x] Listing, images, site and privacy policy ([`docs/store`](docs/store/README.md)); no battery permission; nothing copied by Android
- [ ] Owner: signing key and secrets, DNS and Pages, final application id
- [ ] Owner: Play Console forms, Health Connect among them, then the closed test
