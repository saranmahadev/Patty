# Patty

A minimal, offline-first, open-source personal health tracker for Android.

**Log. Track. Improve.**

Six health dimensions, one personal health record that never leaves your phone.

| | | |
|---|---|---|
| **Body** weight and measurements | **Nutrition** food and recipes | **Water** hydration |
| **Sleep** duration and quality | **Activity** workouts and exercise | **Mood** emotional wellbeing |

> **Status: scaffold.** The project skeleton, data model, calculation engine and complete UI design are in place. Features are being built phase by phase, see [ROADMAP.md](ROADMAP.md). Nothing has been compiled or run yet.

---

## Principles

Every feature has to satisfy at least one of these.

1. **Log immediately.** Record something in seconds, without navigating several screens.
2. **Measure immediately.** Show what the logged information means.
3. **Understand progress.** Compare today with previous days, weeks and months.
4. **Encourage consistency.** Goals, habits and streaks without pressure. A missed day never erases history.
5. **Preserve ownership.** Your health data belongs to you and stays on your device.

Feature acceptance test: can users record it easily, does it produce a measurable result, does it help understanding, does it avoid duplicating something, and does it avoid needless complexity? If not, it does not ship.

### Deliberately excluded

Social features, leaderboards, AI coaching or meal recommendations, public profiles, camera calorie scanning, medical diagnosis, complex workout programming, subscriptions or premium tiers, cloud accounts, gamification, community challenges. Optional integrations (Health Connect, wearables, external backup destinations) stay separate from the core and are never required.

---

## Design

Philosophy **Quiet Precision**, visual style **Swiss editorial minimalism**.

| | |
|---|---|
| Background | Warm Ivory `#FAF7F0` |
| Primary | Forest Green `#1F4D3A` |
| Secondary | Sage `#A9BBA3` |
| Type | Manrope (display and numbers) and Inter (text) |
| Icons | Lucide, 1.75 stroke |
| Components | Material 3, customised |
| Themes | Light and dark |
| Grid | 390 dp wide, 20 dp margins, 8 dp base |

Measurements come first. Hairlines replace cards. One accent colour. No health score.

All 37 screens are designed, light and dark, with realistic example data:
[`docs/design/`](docs/design). The sources are `.dc.html` artboards plus `canvas.json`, which holds the layout. They open in the Claude Design canvas. The design tokens used by the app live in
[`app/src/main/kotlin/com/patty/app/ui/theme/Theme.kt`](app/src/main/kotlin/com/patty/app/ui/theme/Theme.kt).

| Row | Screens |
|---|---|
| Foundations | Design system, bottom navigation |
| Start and Today | Welcome, profile setup, Today (light and dark), customise dashboard, log weight |
| Body and Nutrition | Weight and body, log measurements, nutrition diary, add food, recipe builder, food library |
| Water, Sleep, Mood | Water (light and dark), sleep, log sleep, mood |
| Workout | Workout home, log a walk, strength session, exercise library |
| Progress and History | Progress (light and dark), insights, history calendar, day journal |
| Goals and Habits | Goals, new goal, goal detail, habits, new habit |
| Settings and Data | Settings, data and backup, app lock, reminders |

### Navigation

Five destinations: **Today, Progress, History, Goals, Settings.** The six trackers open from Today and from their Progress views. There are no extra tabs.

---

## Tech stack

| Layer | Choice |
|---|---|
| Language | Kotlin |
| UI | Jetpack Compose, Material 3 |
| Architecture | Clean architecture + MVVM, single module until it hurts |
| Database | Room (SQLite) |
| Navigation | Navigation Compose |
| Serialization | kotlinx.serialization (backups) |
| Charts | Drawn with Compose Canvas |
| DI | Manual `AppContainer` |
| Settings | SharedPreferences, small and device-local |
| Tests | JUnit, Compose UI tests |
| Min / target SDK | 26 / 35 |

### Choices that differ from the original spec

The aim is no bloat. Each of these is revisited if it starts to hurt.

| Spec | Here | Why |
|---|---|---|
| Hilt | Manual DI | A dozen objects do not need a code-generating framework |
| Vico charts | Compose Canvas | Our charts are lines and bars, and the design needs exact control |
| DataStore | SharedPreferences | Four values, no async or migration needs |
| WorkManager | Introduced in the reminders phase | Nothing runs in the background before then |

### Dependencies

Compose (BOM), Material 3, Activity Compose, Lifecycle, Navigation Compose, Room, kotlinx.serialization. Nothing else. No analytics, no crash reporters, no ads, no network libraries. The app does not request the `INTERNET` permission.

---

## Architecture

```
app/src/main/kotlin/com/patty/app/
├── data/        Room entities, DAOs, database, repository, backup, prefs
├── domain/      Pure calculations (Calc), goal and habit rules
└── ui/          Theme, shared components, screens, navigation
```

The full target layout is feature-oriented (`feature/dashboard`, `feature/body`, and so on) and is introduced as each feature lands. See [ROADMAP.md](ROADMAP.md).

### Data model

Original measurements are stored, derived values are calculated when needed, and nothing is duplicated between goals and trackers.

| Entity | Notes |
|---|---|
| `WeightEntry` | kg, instant, local day |
| `WaterEntry` | ml |
| `SleepEntry` | bed and wake instants, quality 1 to 5, belongs to the wake-up day |
| `MoodEntry` | mood 1 to 5, optional energy and stress |
| `WorkoutEntry` | type, minutes, optional distance |
| `Habit`, `HabitCompletion` | frequency, one completion or skip per habit per day |
| `Goal` | category, type, target, unit, baseline `startValue`, status |
| *planned* | `BodyMeasurement`, `Food`, `FoodEntry`, `Recipe`, `RecipeIngredient`, `Exercise`, `WorkoutSet`, `Reminder` |

Rules: every record carries its local calendar day next to its instant, units are explicit, tracker records are soft-deleted, goals keep their starting baseline so edits never rewrite history, and migrations are never destructive.

**Goals update themselves.** A goal stores only its target and baseline. Its current value is computed from the tracker logs.

### Calculation engine

`domain/Calc.kt` is pure Kotlin with no Android, clock or I/O, covered by unit tests in `app/src/test`. It covers BMI, moving averages, sleep duration, bedtime consistency, goal progress, pace, strength volume, nutrition scaling and recipe per-serving, habit streaks (skip-aware, with a grace period for today) and correlation.

---

## Privacy and data ownership

- No account, no cloud, no server, no subscription
- No ads, no trackers, no analytics, no external transmission of health data
- Export everything, import backups, delete individual records or everything
- Backups are versioned and carry a SHA-256 checksum, and import verifies both before changing anything
- Planned: encrypted database, app lock with biometrics, passphrase-protected backups

---

## Building

Requirements: JDK 17 or newer, Android SDK platform 35 and build-tools 35.

```bash
# point Gradle at your SDK once
echo "sdk.dir=/path/to/Android/sdk" > local.properties

./gradlew testDebugUnitTest   # calculation engine tests
./gradlew assembleDebug       # debug APK
```

The scaffold has not been built yet. The first phase includes getting a green build and CI.

---

## Contributing

Work happens phase by phase, one feature at a time, as listed in [ROADMAP.md](ROADMAP.md). Before proposing anything, run it through the feature acceptance test above. Design changes start from `docs/design` so that the screens and the code stay in step.

## Licence

To be decided before the first release. Open source is a requirement, and a licence file will be added in Phase 1.
