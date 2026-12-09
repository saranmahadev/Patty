import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

/// Every logged thing is a moment on the timeline. Typed detail lives in
/// per-tracker tables added in later phases. See specs/03-data-model.md.
class Moments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()(); // water|weight|mood|sleep|workout|food
  IntColumn get at => integer()(); // UTC epoch millis
  TextColumn get localDate => text()(); // yyyy-MM-dd the user saw
  IntColumn get tzOffsetMin => integer()();
  IntColumn get deletedAt => integer().nullable()(); // soft delete
}

@DriftDatabase(tables: [Moments])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  static Future<AppDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    return AppDatabase(NativeDatabase.createInBackground(
        File(p.join(dir.path, 'patty.sqlite'))));
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Future versions add onUpgrade steps; never drop user tables.
      );
}
