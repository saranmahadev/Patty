# Data model

One `log` row per logged moment plus one typed detail row. Domain classes are sealed under `Log`.

## log
| Field | Note |
|---|---|
| id | UUID text, primary key |
| type | water, weight, measurement, mood, sleep, workout, food |
| created_at_ms | UTC epoch millis. For sleep: the wake-up time |
| tz_offset_minutes | offset when logged |
| local_day | `yyyy-MM-dd` the user saw (indexed with type) |
| edited_at_ms, deleted_at_ms | nullable; soft delete goes to Trash, purged after 30 days |

## Detail tables (cascade on delete)
water_log(ml) · weight_log(kg, body_fat_pct, note) · measurement_log(site, cm, note) · mood_log(level 1-5, energy, stress, note) · sleep_log(bed_minutes, wake_minutes, quality, note) · workout_log(kind, name, duration_min, distance_km, note) + workout_set(position, exercise, reps, weight_kg) · food_log(meal, name, grams, kcal, protein, carbs, fat, fiber, food_id): a snapshot of what was eaten.

## Catalogues and planners (added by phase)
food, recipe, recipe_item, exercise, workout_template (Phases 3-4); goal, habit, habit_day (Phase 5).

## Photos and Health Connect (schema 2 and 3)
- attachment(id, log_id, width, height, created_at_ms): photos on weigh-ins and meals (files live encrypted in the vault).
- log gains `source` ('patty' or 'healthconnect'), `external_id`, `external_origin` (the app's name) and `hc_written_ms` (the version last written to Health Connect, so a save is written once and an edit again).
- hc_inbox(id, type, external_id, origin, origin_name, start_ms, payload, state pending/accepted/skipped, duplicate_of, received_ms): records waiting for the user. They are in no total until accepted.

## Rules
- Store metric originals; convert only for display (`Units`).
- Keep UTC time and the user's local day.
- Soft delete trackers; goals keep their baseline and never store a current value.
- Migrations additive: bump `schemaVersion`, add `onUpgrade`.
- The database is encrypted; the key lives in the Keystore. A build without a cipher fails at open.
