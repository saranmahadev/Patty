import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:patty/data/database.dart';
import 'package:patty/data/log_repository.dart';

/// In-memory database with a movable clock and sequential ids.
class RepoHarness {
  RepoHarness({DateTime? start, Duration offset = Duration.zero})
    : now = start ?? DateTime.utc(2026, 11, 22, 8) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    repo = LogRepository(
      db,
      clock: () => now,
      newId: () => 'id${++_n}',
      offsetOf: (_) => offset,
    );
  }

  late final AppDatabase db;
  late final LogRepository repo;
  DateTime now;
  int _n = 0;

  Future<void> close() => db.close();
}
