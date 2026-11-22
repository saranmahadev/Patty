# Roadmap

Patty is built in small phases. Each phase ends with something usable on a real phone, a green build and tests for its calculations. Nothing in a later phase starts until the earlier one is done.

**Rule for every phase:** logging stays fast. Core flows meet these targets before the phase is closed.

| Flow | Target |
|---|---|
| Log water | One tap |
| Log weight from Today | Two taps and no form |
| Log a walk | Two taps plus a duration |
| Repeat a usual breakfast | One or two taps |
| Log last night's sleep | One entry |
| Log mood | A few seconds |

Legend: `[x]` done, `[ ]` to do.

---

## Phase 0. Scaffold and design

- [x] Complete UI design: 37 screens, light and dark (`docs/design`)
- [x] Design system: palette, type scale, icons, components, navigation rules
- [x] Gradle project: Kotlin 2.0, Compose, Room, Navigation, kotlinx.serialization, version catalog, wrapper
- [x] Data model v1 (Room): weight, water, sleep, mood, workout, habit, completion, goal
- [x] Repository and DAOs, soft deletion
- [x] Backup format v1: schema version, SHA-256 checksum, verified atomic import
- [x] Pure calculation engine with unit tests
- [x] Theme tokens, Manrope and Inter bundled
- [ ] **First green build** (not yet compiled)

## Phase 1. Shell and Today

Goal: an app that opens, looks right and shows real numbers.

- [ ] Green `assembleDebug` and `testDebugUnitTest`
- [ ] GitHub Actions: build and unit tests on every push
- [ ] Licence file
- [ ] Theme: Manrope and Inter type scale, light and dark, shared components (eyebrow, big number, hairline, meter, chip, segmented control)
- [ ] Lucide icon set as `ImageVector`s built from the design's path data
- [ ] Navigation: five tabs, tracker routes, back handling
- [ ] Welcome and profile setup (units, height, birth date, which trackers to track)
- [ ] Today: daily overview, quick logging grid, morning weigh-in stepper, habits, active goal
- [ ] Customise dashboard (show, hide, reorder)
- [ ] Compose UI tests for the Today flow

**Done when:** a new install reaches Today in three taps and shows live data.

## Phase 2. Water and Body

- [ ] Water: quick add (configurable servings), custom amount, edit and delete entries, daily and weekly views, target
- [ ] Weight: log from Today and from Body, 7-day average, change over period, BMI, history list
- [ ] Weight chart with target line (Canvas), time filters 7D, 30D, 90D, 6M, 1Y, All, custom
- [ ] Body measurements and body fat, baseline comparison table (adds `BodyMeasurement`, migration 1 to 2)
- [ ] Shared chart components: line, bars, floating range bars

## Phase 3. Sleep and Mood

- [ ] Sleep: one entry, log the previous night in the morning, time pickers, quality 1 to 5
- [ ] Sleep stats: average, consistency (bedtime spread), average quality, duration vs target, bedtime and wake pattern
- [ ] Mood: five-level scale, energy and stress, short note, 14-day trend, weekly distribution
- [ ] Mood vs sleep observation

## Phase 4. Workout

- [ ] Quick cardio: walking, running, cycling, swimming, yoga, stretching, other, duration, optional distance, calculated pace
- [ ] Strength sessions: exercises, sets, reps, weight, volume (adds `Exercise`, `WorkoutSet`, migration)
- [ ] Exercise library (built-in, offline) and custom exercises
- [ ] Templates, favourites, repeat previous workout
- [ ] Weekly frequency, active minutes, distance, strength progression, active days

## Phase 5. Nutrition

- [ ] Built-in offline food database (per 100 g and per serving), search, categories
- [ ] Custom foods, favourites, recents
- [ ] Meal logging by type with serving size and unit
- [ ] Repeat previous meal or usual breakfast in one or two taps
- [ ] Recipes: ingredients, quantities, servings, calculated per-serving nutrition, log directly as a meal
- [ ] Daily totals vs targets, choice of displayed nutrients (calories and macros by default)
- [ ] Source and licence of the food dataset documented (must be redistributable)

## Phase 6. Goals and Habits

- [ ] Goals for every tracker: target, daily, weekly and consistency types
- [ ] Automatic progress from logs, with a baseline captured at creation
- [ ] Pause, resume, complete, edit, goal history
- [ ] Habits: icon, category, frequency, optional reminder, mark, undo, skip
- [ ] Habit calendar, current and longest streak, totals, weekly and monthly rates
- [ ] Non-punitive streak rules covered by tests (already in `Calc.streak`)

## Phase 7. Progress, Insights and History

- [ ] Progress overview with per-module trends and shared time filters
- [ ] Cross-category insights, worded as observations and never as causes:
  sleep vs mood, workouts vs mood, sleep consistency, nutrition consistency, weight trend vs activity
- [ ] Unified calendar showing which trackers have entries each day
- [ ] Day journal with edit and delete of any entry

## Phase 8. Data ownership and security

- [ ] Backup and restore UI with a chosen location (Storage Access Framework)
- [ ] JSON backup (format exists), CSV export per tracker, ZIP package
- [ ] Recoverable delete (30 days) and delete all data
- [ ] Encrypted local database
- [ ] App lock: PIN, biometrics, lock on background
- [ ] Passphrase-protected backups
- [ ] Safe migration tests for every schema version
- [ ] Optional device-to-device transfer, no account

## Phase 9. Reminders, units and polish

- [ ] Reminders (all off by default): morning weight, water, meals, sleep, mood, per habit. WorkManager enters here
- [ ] Quiet hours, notification permission flow
- [ ] Metric and imperial units throughout, with explicit stored units
- [ ] Accessibility: touch targets of at least 48 dp, TalkBack labels, contrast, font scaling
- [ ] Performance pass: startup, long histories, chart drawing
- [ ] Optional Health Connect import and export, isolated from the core
- [ ] Release build, signing, F-Droid and GitHub Releases metadata

---

## Quality bar for every phase

- Calculations are in `domain`, deterministic and unit tested
- Room migrations are tested, never destructive
- Each screen is checked against its design in `docs/design`, light and dark
- No network permission, no third-party analytics, ever
- New dependencies need a written reason in the pull request

## Open decisions

| Question | Options | Decide by |
|---|---|---|
| Licence | GPL-3.0, Apache-2.0 or MIT | Phase 1 |
| Food dataset | USDA FoodData Central (public domain) or Open Food Facts (ODbL) | Phase 5 |
| Database encryption | SQLCipher or app-level encryption of sensitive columns | Phase 8 |
| Module split | Stay single-module or split `core` and `feature` | When build times hurt |
| Distribution | GitHub Releases only, or F-Droid as well | Phase 9 |
