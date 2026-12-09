# CLAUDE.md

Guidance for Claude Code in this repo. Read [PROCESS.md](PROCESS.md) and the relevant `specs/` file before changing anything.

## Project
Patty: offline-first Android health tracker in Flutter. Specs in `specs/` are the source of truth.

## Environment (cloud container)
```bash
export PATH=/opt/flutter/bin:$PATH ANDROID_HOME=/opt/android
git config --global --add safe.directory /opt/flutter   # once per container
```
- Flutter stable and Android SDK 36 live in `/opt`. If missing: download Flutter from `storage.googleapis.com/flutter_infra_release/releases/` and install SDK packages `platforms;android-36`, `build-tools;36.0.0`, `build-tools;28.0.3` with `/opt/android/cmdline-tools/latest/bin/sdkmanager`.
- Running as root prints a warning; it is harmless.
- `github.com` raw downloads are blocked; fonts come from `fonts.gstatic.com`.

## Commands
```bash
flutter pub get
dart run build_runner build      # regenerate Drift code after table changes
flutter analyze
flutter test
flutter build apk --debug
scripts/spec_check.sh
```

## Rules
- Branch: `claude/health-tracker-design-ku0kwb` only. No PR, merge or force-push unless asked.
- Commit prefixes `spec|feat|test|fix|chore|docs`; end commits with the attribution lines the session gives.
- Spec first, then tests, then code. Spec and code must agree in every commit.
- Calculations live in `lib/domain/calc.dart`, pure Dart, tested.
- Import Material from `package:material_ui/material_ui.dart` (`package:flutter/material.dart` is deprecated in this Flutter).
- Never add network permission, analytics, ads or accounts.
- Never hard-code displayed numbers. Never destructive migrations; bump `schemaVersion` and add `onUpgrade`.
- Design: tokens in `lib/core/theme/tokens.dart`, boards in `specs/design`. Hairlines instead of cards, large Manrope numbers, caps eyebrow labels, no health score.
- Insights are observations, never causes or medical claims.
- Do not add dependencies without a reason recorded in `specs/02-architecture.md`.
