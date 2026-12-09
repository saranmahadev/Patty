# Roadmap

Nine phases. A phase is done when every criterion in its specs is `done` and the gate in [PROCESS.md](PROCESS.md) passes. Finished phases are tagged `phase-N`.

Legend: `[x]` done, `[ ]` todo.

## Phase 0: Foundation
- [x] Flutter project (Android), Drift/SQLite, minimal dependencies
- [x] Quiet Precision theme, light and dark, fonts bundled
- [x] Five-tab shell
- [x] Pure calculation library with tests
- [x] `specs/`, README, ROADMAP, PROCESS, CLAUDE
- [x] Debug APK builds

## Phase 1: Moments and Today
- [ ] Moment record that every tracker feeds
- [ ] Fast-capture sheet with one tap per tracker
- [ ] Today timeline with daily totals
- [ ] Today screen matching the design, light and dark

## Phase 2: Water, Weight and Mood
- [ ] One-tap water, custom quantity, edit and delete, daily target
- [ ] Weigh-in from Today, BMI, 7-day average
- [ ] Five-level mood with energy, stress and a note
- [ ] Simple charts and time filters (7d, 30d, 90d, 6m, 1y, all, custom)

## Phase 3: Sleep and Workouts
- [ ] One-entry sleep log, log last night, consistency
- [ ] Quick cardio (a walk in two taps) with calculated pace
- [ ] Strength sets, templates, repeat last workout
- [ ] Exercise library

## Phase 4: Nutrition
- [ ] Offline food database, custom foods, favourites, recents
- [ ] Meals by type, repeat a previous meal
- [ ] Recipes with automatic per-serving nutrition
- [ ] Daily totals against targets

## Phase 5: Goals and Habits
- [ ] Target, daily, weekly and consistency goals, progress from logs
- [ ] Pause, resume, complete, goal history
- [ ] Habits with calendar, skip, undo
- [ ] Skip-aware streaks and completion rates

## Phase 6: History and Insights
- [ ] Unified calendar and day journal
- [ ] Per-tracker progress views
- [ ] Cross-tracker observations (worded as patterns, not causes)

## Phase 7: Data ownership
- [ ] JSON backup and restore with schema version and checksum
- [ ] CSV export, ZIP package
- [ ] Delete a record, delete everything
- [ ] App lock with biometrics, encrypted database

## Phase 8: Polish and release
- [ ] Optional reminders, off by default
- [ ] Metric and imperial units
- [ ] Customisable dashboard
- [ ] Accessibility pass, release build
- [ ] Optional Health Connect

## Open decisions
- Licence
- Offline food dataset (source and licence)
- Database encryption approach
