# 0004 Health Connect is not in 1.0

Status: decided, revisit after release.

Health Connect would let Patty read and write data shared with other apps. It needs a plugin, a set of health permissions and an extra privacy-policy screen, all of which widen what the app can touch. The core promise is that data stays on the device and the permission list is short. It also cannot be exercised without a device, so it would ship untested.

Decision: leave it out of 1.0. Settings shows it as an optional integration that is not part of this version. Everything else works without it, as the product spec requires. If it is added later it lives in its own module, off by default, behind a seam, and `tool/check_manifest.dart` gains its permissions only then.

## What it would take

Rough effort for one developer: 8 to 10 working days, of which about 2 need a real phone.

1. **Platform setup (1 day).** Raise `minSdk` to 26. Add the `health` plugin (or a small Kotlin channel over `androidx.health.connect:connect-client`). Declare one read and one write permission per data type used (`READ_WEIGHT`, `WRITE_WEIGHT`, `HYDRATION`, `SLEEP`, `EXERCISE`, `NUTRITION`), a `<queries>` entry for the Health Connect package, and an activity that answers `ACTION_SHOW_PERMISSIONS_RATIONALE` (the privacy screen Health Connect requires before it shows the permission dialog). `MainActivity` is already a `FragmentActivity`. On Android 13 and older the user must also install the Health Connect app.
2. **A seam (1 day).** `HealthSync` interface with `available`, `requestPermissions`, `read(since)` and `write(records)`, plus a fake for tests, the same pattern as `BackupIo` and `BiometricAuth`.
3. **Mapping (2 days).** Weight, water, sleep, workouts and food map to `WeightRecord`, `HydrationRecord`, `SleepSessionRecord`, `ExerciseSessionRecord` and `NutritionRecord`. Mood has no Health Connect type and stays local. Patty already stores UTC plus the offset, which maps to an `Instant` and `ZoneOffset`.
4. **Schema v2 (1 to 2 days).** Add `source` and `external_id` columns to `log` with an additive `onUpgrade`, use Patty's log id as the `clientRecordId` so writes are idempotent, track a changes token for incremental reads, and decide conflicts (Patty wins for its own records, imports never overwrite). Backup and restore must carry the new columns, and `BAK-8` already fails until they do.
5. **Settings (1 day).** An opt-in screen: separate read and write switches per type, permission status, last sync, and a disconnect that does not delete Patty data. Off by default.
6. **Guardrails (0.5 day).** Extend `tool/check_manifest.dart` and `scripts/check_apk_permissions.sh` so the health permissions are allowed only for the types listed, and `INTERNET` stays forbidden. Health Connect needs no network.
7. **Tests and device pass (2 days).** Contract tests against the fake for mapping, dedupe and conflicts. The real behaviour, including permission prompts and rationale screen, can only be verified on an Android 14 phone or emulator, so those criteria stay `[?]` until then.

Distribution by GitHub APK needs no Play Console review. A Play Store release would add the health-permissions declaration form and a hosted privacy policy.
