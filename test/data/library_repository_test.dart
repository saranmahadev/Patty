import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/database.dart';
import 'package:patty/data/library_repository.dart';

void main() {
  late AppDatabase db;
  late LibraryRepository lib;
  var n = 0;
  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    lib = LibraryRepository(db, newId: () => 'x${++n}');
  });
  tearDown(() => db.close());

  test('EXL-1 the exercise library is seeded once and works offline', () async {
    await lib.seedIfEmpty();
    await lib.seedIfEmpty();
    final all = await lib.watchExercises().first;
    expect(all.length, greaterThan(30));
    expect(all.map((e) => e.name).toSet().length, all.length);
  });

  test('EXL-2 search and category filters', () async {
    await lib.seedIfEmpty();
    final q = await lib.watchExercises(query: 'squat').first;
    expect(q.every((e) => e.name.toLowerCase().contains('squat')), isTrue);
    final c = await lib.watchExercises(category: 'Core').first;
    expect(c, isNotEmpty);
    expect(c.every((e) => e.category == 'Core'), isTrue);
  });

  test(
    'EXL-3 custom exercises can be created and deleted, built-ins cannot',
    () async {
      await lib.seedIfEmpty();
      final id = await lib.createExercise(
        'Sled push',
        'Full body',
        equipment: 'Sled',
      );
      expect(
        (await lib.watchExercises(query: 'sled').first).single.custom,
        isTrue,
      );
      await lib.deleteExercise(id);
      expect(await lib.watchExercises(query: 'sled').first, isEmpty);
      await lib.deleteExercise('seed-0');
      expect(
        (await lib.watchExercises(query: 'Squat').first).any(
          (e) => e.id == 'seed-0',
        ),
        isTrue,
      );
      expect(() => lib.createExercise(' ', 'Core'), throwsArgumentError);
    },
  );

  test('WRK-3 templates save, favourite first, delete', () async {
    final a = await lib.saveTemplate(
      name: 'Morning walk',
      kind: 'walking',
      durationMin: 30,
    );
    final b = await lib.saveTemplate(
      name: 'Back day',
      kind: 'strength',
      durationMin: 50,
    );
    await lib.setTemplateFavourite(b, true);
    final list = await lib.watchTemplates().first;
    expect(list.first.name, 'Back day');
    await lib.deleteTemplate(a);
    expect((await lib.watchTemplates().first).length, 1);
  });
}
