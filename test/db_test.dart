import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/core/db/database.dart';

void main() {
  test('DB-1 schema v1 creates and stores a moment', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.moments).insert(MomentsCompanion.insert(
        kind: 'water', at: 0, localDate: '2026-11-22', tzOffsetMin: 0));
    final rows = await db.select(db.moments).get();
    expect(rows.single.kind, 'water');
    expect(rows.single.deletedAt, isNull);
    expect(db.schemaVersion, 1);
  });
}
