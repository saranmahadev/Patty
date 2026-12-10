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
**Exit gate:** a beta on a real phone, then release signing.

- [x] MIT licence
- [x] GitHub Actions builds and publishes the APK on every merge to `main`
- [ ] Walk every `[?]` item on a real device (reminders, biometrics, share and restore, visual match)
- [ ] Release signing with a real keystore
- [ ] Health Connect, if wanted (plan in `specs/decisions/0004-health-connect.md`)

## Decided
- Licence: MIT (`specs/decisions/0005-licence-and-releases.md`)
- Offline food dataset: `specs/decisions/0003-food-dataset.md`
- Database encryption: SQLite3 Multiple Ciphers, key in the Android Keystore
