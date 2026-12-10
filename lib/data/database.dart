import 'package:drift/drift.dart';

import 'tables.dart';

part 'database.g.dart';

/// The single Drift database. Schema changes are additive: bump
/// [schemaVersion] and add an `onUpgrade` step; never drop user tables.
@DriftDatabase(
  tables: [
    Logs,
    WaterLogs,
    WeightLogs,
    MeasurementLogs,
    MoodLogs,
    SleepLogs,
    WorkoutLogs,
    WorkoutSets,
    FoodLogs,
    Foods,
    Recipes,
    RecipeItems,
    Exercises,
    WorkoutTemplates,
    Goals,
    Habits,
    HabitDays,
    Attachments,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const currentSchemaVersion = 2;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS log_day_order ON log '
        '(local_day, created_at_ms)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS log_type_day ON log '
        '(type, local_day)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS attachment_log ON attachment (log_id)',
      );
    },
    onUpgrade: (m, from, to) async {
      // Schema 2 adds photo attachments. Additive: nothing is dropped.
      if (from < 2) {
        await m.createTable(attachments);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS attachment_log ON attachment (log_id)',
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
