# Data model

Unified foundation, separate typed detail per tracker.

## Moment (implemented, schema v1)
| Field | Type | Note |
|---|---|---|
| id | int | primary key |
| kind | text | water, weight, mood, sleep, workout, food |
| at | int | UTC epoch millis |
| localDate | text | `yyyy-MM-dd` the user saw |
| tzOffsetMin | int | offset when logged |
| deletedAt | int? | soft delete |

## Planned entities (added by phase)
UserProfile, WeightEntry, BodyMeasurement, Food, FoodEntry, Recipe, RecipeIngredient, WaterEntry, SleepEntry, Workout, Exercise, WorkoutSet, MoodEntry, Goal, Habit, HabitCompletion, Reminder. Each detail row references its moment.

## Rules
- Store original measurements and units explicitly; derive results when needed.
- Keep both UTC time and the user's local date.
- Soft-delete tracker records; goals keep their baseline and never store current value.
- Edits to goals and habits preserve history.
- Migrations are additive: bump `schemaVersion`, add `onUpgrade`, never drop user tables.
- Backups carry a schema version and checksum (Phase 7).
