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

On top of the trackers: a **Today** dashboard, **goals** that update themselves from your logs, **habits** with kind streaks, **progress** charts, one **history** calendar, and **backup** you control. Optionally, Patty can share logs with other health apps through **Health Connect** (off by default): what comes in waits for you to accept it, and you decide every conflict.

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
  app/ shell/ design/ data/ settings/ lock/ backup/ reminders/
  domain/    logs, calculations, units, goals, habits, insights (no Flutter, no I/O)
  today/ water/ weight/ mood/ sleep/ workout/ nutrition/ goals/ history/ progress/
specs/       the application, described: product, design, data, features, decisions
test/        tests named after spec criteria
scripts/     spec and permission checks
```

## Build

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze && flutter test
flutter build apk --debug
```

## Download

Beta builds are on the [Releases](../../releases) page as `patty-<version>.apk`. They are signed with a debug key until the signing secrets are set, so Android will ask you to allow installing from your browser or files app.

## Signing

```bash
keytool -genkeypair -v -keystore android/release.jks -alias patty -keyalg RSA -keysize 4096 -validity 10000
```

Put `storeFile=release.jks`, `storePassword`, `keyAlias` and `keyPassword` in `android/key.properties` (ignored by git). For the workflow, set the secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD`. Keep a copy of the key. Moving from a debug-signed beta to a signed build needs one uninstall, so back up in the app first.

## Store and site

[`docs/store`](docs/store/README.md) has the Google Play listing and images, and how `site/` goes online at patty.saranmahadev.in.

## Releases

Merging to `main` builds the release APK in GitHub Actions and publishes it. Nothing is committed back to the repository.

- The base version is `version:` in `pubspec.yaml` (for example `1.0.0`).
- Each merge becomes the next pre-release of that base: `v1.0.0-rc.1`, `v1.0.0-rc.2`, ...
- Run the **Release** workflow by hand with *stable* ticked to publish `v1.0.0` itself. After that, the next merge starts `v1.0.1-rc.1` automatically.
- The release job refuses to publish if format, analysis, tests, the spec check, the manifest check or the permission check fail.

## Working on Patty

- The application is described in [`specs/`](specs/README.md); code follows the specs.
- Phases and status: [`ROADMAP.md`](ROADMAP.md).
- How each change is made: [`PROCESS.md`](PROCESS.md).
- Environment and agent setup: [`CLAUDE.md`](CLAUDE.md).

## Licence

MIT. See [`LICENSE`](LICENSE).
