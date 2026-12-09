# Patty

**Log. Track. Improve.**

Patty is a minimal, offline-first, open-source personal health tracker for Android. Everything you log is a quick *moment* on one daily timeline, and your data stays on your device.

## What it tracks

| Tracker | Records |
|---|---|
| Body | Weight, measurements, body fat |
| Nutrition | Food, meals, recipes |
| Water | Hydration, one tap |
| Sleep | Duration, quality, consistency |
| Workout | Cardio, strength, templates |
| Mood | Mood, energy, stress, a short note |

On top of the trackers: a **Today** dashboard, **goals** that update themselves from your logs, **habits** with kind streaks, **progress** charts, one **history** calendar, and **backup** you control.

## Principles

1. **Log immediately.** Seconds, not screens.
2. **Measure immediately.** Show what a log means.
3. **Understand progress.** Compare with earlier days, weeks and months.
4. **Encourage consistency** without pressure. A missed day never erases history.
5. **Preserve ownership.** No account, cloud, ads, analytics or subscription.

Deliberately not included: social features, leaderboards, AI coaching, gamification, health scores, medical claims.

## Design

Quiet Precision: Swiss editorial minimalism. Warm Ivory background, Forest Green primary, Sage secondary, Manrope for numbers and titles, Inter for text, Lucide icons, Material 3 customised, light and dark. The 37 reference screens are in [`specs/design`](specs/design). Tokens and rules are in [`specs/01-design-system.md`](specs/01-design-system.md).

## Stack

Flutter (Android first), Drift on encrypted SQLite (SQLite3 Multiple Ciphers), pure-Dart calculations. No network permission. Architecture and workflow follow the sibling project Moment; see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Repository layout

```
lib/
  app/ shell/ design/ data/ settings/
  domain/    Log, calculations, units (no Flutter, no I/O)
  features/  one folder per feature (shell, water, weight, ...)
specs/       the application, described: product, design, data, features
test/        tests named after spec criteria
scripts/     spec and quality checks
```

## Build

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze && flutter test
flutter build apk --debug
```

## Working on Patty

- The application is described in [`specs/`](specs/README.md); code follows the specs.
- Phases and status: [`ROADMAP.md`](ROADMAP.md).
- How each change is made: [`PROCESS.md`](PROCESS.md).
- Environment and agent setup: [`CLAUDE.md`](CLAUDE.md).

## Licence

Not chosen yet. See [`specs/decisions`](specs/decisions).
