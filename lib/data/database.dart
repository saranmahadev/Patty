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
    HcInbox,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static const currentSchemaVersion = 3;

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
      await customStatement(
        'CREATE INDEX IF NOT EXISTS hc_inbox_external ON hc_inbox (external_id)',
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
      // Schema 3 adds where a log came from and the Health Connect inbox.
      if (from < 3) {
        final have = {
          for (final r in await customSelect('PRAGMA table_info(log)').get())
            r.data['name'],
        };
        if (!have.contains('source')) await m.addColumn(logs, logs.source);
        if (!have.contains('external_id')) {
          await m.addColumn(logs, logs.externalId);
        }
        if (!have.contains('external_origin')) {
          await m.addColumn(logs, logs.externalOrigin);
        }
        if (!have.contains('hc_written_ms')) {
          await m.addColumn(logs, logs.hcWrittenMs);
        }
        await m.createTable(hcInbox);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS hc_inbox_external ON hc_inbox (external_id)',
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
