# CLAUDE.md

Patty: offline-first Android health tracker in Flutter. Architecture and workflow follow the sibling project Moment (`saranmahadev/Moment`): feature-first `lib/`, Drift on encrypted SQLite, injected clock and ids, seams with fakes, strict test-first. Read `PROCESS.md`, `docs/ARCHITECTURE.md` and the relevant `specs/` file before changing anything.

## Environment (cloud container)
```bash
export PATH=/opt/flutter/bin:$PATH ANDROID_HOME=/opt/android
git config --global --add safe.directory /opt/flutter   # once per container
```
- Flutter stable (3.50.x) and Android SDK 36 live in `/opt`. If missing, install Flutter from `storage.googleapis.com/flutter_infra_release/releases/` and SDK packages `platforms;android-36`, `build-tools;36.0.0`, `build-tools;28.0.3` with `/opt/android/cmdline-tools/latest/bin/sdkmanager`.
- Maven can answer 429 during Gradle builds; retry after a minute.
- `github.com` raw downloads are blocked; fonts come from `fonts.gstatic.com`.

## Commands
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # Drift code (not committed)
dart format --set-exit-if-changed lib test tool
flutter analyze
flutter test
dart run tool/check_manifest.dart
scripts/spec_check.sh
flutter build apk --debug
```

## Rules
- Branch `claude/health-tracker-design-ku0kwb` only. No PR, merge or force-push unless asked.
- Loop: spec, then `test:` (red), then `feat:` (green); end commits with the attribution lines the session gives.
- Import Material from `package:material_ui/material_ui.dart`.
- Colours only from `PattyTokens` (`context.tokens`); fixed colours only in `lib/design/tokens.dart` (and `Colors.transparent`).
- Never add a network permission, analytics, ads or accounts. Do not mix `sqlite3_flutter_libs` with the sqlite3mc hook in `pubspec.yaml`.
- Never hard-code displayed numbers; never destructive migrations (bump `schemaVersion`, add `onUpgrade`).
- No `*.g.dart` in git. No health score. Insights are observations, not causes.
- A screen never reads every log to show a few; use date windows.
- Widget tests with the database: use `AppHarness.run` (real async), never `pumpAndSettle`, pump one frame before the animation pump.
- Dependencies need a reason in `specs/02-architecture.md`.

## State
See `ROADMAP.md` for phase status and `CHANGELOG.md` for releases.
