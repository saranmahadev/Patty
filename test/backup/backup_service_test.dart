import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/backup/backup_service.dart';
import 'package:patty/data/library_repository.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';

import '../support/repo_harness.dart';

BackupService svc(RepoHarness h) => BackupService(
  h.db,
  h.repo,
  library: LibraryRepository(h.db, newId: () => 'lib${h.now.microsecond}'),
  clock: () => DateTime.utc(2026, 11, 22, 9),
);

Future<Map<String, List<Map<String, Object?>>>> dump(RepoHarness h) async {
  final out = <String, List<Map<String, Object?>>>{};
  for (final t in BackupService.tableOrder) {
    final rows = await h.db
        .customSelect('SELECT * FROM "$t" ORDER BY 1, 2')
        .get();
    out[t] = [for (final r in rows) Map<String, Object?>.of(r.data)];
  }
  return out;
}

Future<void> populate(RepoHarness h) async {
  final r = h.repo;
  await LibraryRepository(h.db).seedIfEmpty();
  await r.createWater(250);
  await r.createWeight(95.4, bodyFatPct: 22, note: 'morning');
  await r.createMood(4, energy: 3, stress: 2, note: 'ok');
  await r.createSleep(
    bedMinutes: 23 * 60,
    wakeMinutes: 7 * 60,
    wake: DateTime.utc(2026, 11, 22, 7),
    quality: 4,
  );
  await r.createWorkout(
    kind: WorkoutKind.strength,
    durationMin: 40,
    sets: const [
      WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 100),
      WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 102.5),
    ],
  );
  await h.db.customStatement(
    "INSERT INTO goal (id,name,category,kind,metric,target,unit,start_date,status) "
    "VALUES ('g1','Water','water','daily','water',2500,'ml','2026-11-01','active')",
  );
  await h.db.customStatement(
    "INSERT INTO habit (id,name,icon,category,times_per_week,start_date) "
    "VALUES ('h1','Walk','walk','workout',7,'2026-11-01')",
  );
  await h.db.customStatement(
    "INSERT INTO habit_day (habit_id,day,state) VALUES ('h1','2026-11-21','done')",
  );
}

void main() {
  late RepoHarness a, b;
  setUp(() {
    a = RepoHarness();
    b = RepoHarness();
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test(
    'BAK-1 export has format, schema, time, every table and a checksum',
    () async {
      await populate(a);
      final j = jsonDecode(await svc(a).exportJson()) as Map<String, dynamic>;
      expect(j['format'], 'patty-backup');
      expect(j['schemaVersion'], a.db.schemaVersion);
      expect(j['createdAt'], '2026-11-22T09:00:00.000Z');
      expect((j['data'] as Map).keys, BackupService.tableOrder);
      expect((j['sha256'] as String).length, 64);
    },
  );

  test('BAK-2 restore into an empty database gives identical rows', () async {
    await populate(a);
    final json = await svc(a).exportJson();
    await svc(b).restoreBytes(utf8.encode(json));
    expect(await dump(b), await dump(a));
    final sets = await b.db.customSelect('SELECT * FROM workout_set').get();
    expect(sets, hasLength(2));
  });

  test('BAK-3 restore replaces existing data', () async {
    await populate(a);
    await b.repo.createWater(999);
    await svc(b).restoreBytes(utf8.encode(await svc(a).exportJson()));
    final w = await b.db.customSelect('SELECT ml FROM water_log').get();
    expect(w.map((r) => r.data['ml']), [250]);
  });

  test('BAK-3 a failed restore leaves the existing data untouched', () async {
    await b.repo.createWater(999);
    final before = await dump(b);
    final data = {
      for (final t in BackupService.tableOrder) t: <Map<String, Object?>>[],
      // A habit day whose habit does not exist breaks a foreign key.
      'habit_day': [
        {'habit_id': 'nope', 'day': '2026-11-01', 'state': 'done'},
      ],
    };
    final env = jsonEncode({
      'format': 'patty-backup',
      'version': 1,
      'schemaVersion': b.db.schemaVersion,
      'createdAt': '2026-11-22T09:00:00.000Z',
      'data': data,
      'settings': null,
      'sha256': BackupService.checksum(data, null),
    });
    await expectLater(
      svc(b).restoreBytes(utf8.encode(env)),
      throwsA(isA<Object>()),
    );
    expect(await dump(b), before);
  });

  test(
    'BAK-4 a tampered file fails the checksum and changes nothing',
    () async {
      await populate(a);
      await b.repo.createWater(999);
      final before = await dump(b);
      final tampered = (await svc(
        a,
      ).exportJson()).replaceFirst('"ml":250', '"ml":251');
      await expectLater(
        svc(b).restoreBytes(utf8.encode(tampered)),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupError.checksum,
          ),
        ),
      );
      expect(await dump(b), before);
    },
  );

  test('BAK-5 files that are not backups are rejected', () async {
    for (final bad in ['hello', '{"format":"other"}', '{bad', '[]']) {
      await expectLater(
        svc(a).restoreBytes(utf8.encode(bad)),
        throwsA(isA<BackupException>()),
        reason: bad,
      );
    }
  });

  test('BAK-6 newer schema refused, older accepted', () async {
    await populate(a);
    final j = jsonDecode(await svc(a).exportJson()) as Map<String, dynamic>;
    j['schemaVersion'] = a.db.schemaVersion + 1;
    await expectLater(
      svc(b).restoreBytes(utf8.encode(jsonEncode(j))),
      throwsA(
        isA<BackupException>().having(
          (e) => e.kind,
          'kind',
          BackupError.newerSchema,
        ),
      ),
    );
    j['schemaVersion'] = 0;
    await svc(b).restoreBytes(utf8.encode(jsonEncode(j)));
    expect(await dump(b), await dump(a));
  });

  test('BAK-7 settings travel in the backup', () async {
    final json = await svc(a).exportJson(settings: {'imperial': true});
    final r = await svc(b).restoreBytes(utf8.encode(json));
    expect(r.settings, {'imperial': true});
  });

  test('BAK-8 every database table is in the backup', () {
    expect(
      a.db.allTables.map((t) => t.actualTableName).toSet(),
      BackupService.tableOrder.toSet(),
    );
  });

  test('BAK-9 a passphrase backup needs the passphrase', () async {
    await populate(a);
    final bytes = await svc(a)
        .exportEncrypted('correct horse', iterations: 1000);
    expect(utf8.decode(bytes), isNot(contains('Squat')));
    await expectLater(
      svc(b).restoreBytes(bytes),
      throwsA(
        isA<BackupException>().having(
          (e) => e.kind,
          'kind',
          BackupError.needsPassphrase,
        ),
      ),
    );
    await expectLater(
      svc(b).restoreBytes(bytes, passphrase: 'wrong'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.kind,
          'kind',
          BackupError.wrongPassphrase,
        ),
      ),
    );
    await svc(b).restoreBytes(bytes, passphrase: 'correct horse');
    expect(await dump(b), await dump(a));
  });

  test('BAK-10 CSV has a file per tracker and neutralises formulas', () async {
    await a.repo.createWater(250);
    await a.repo.createWeight(-1.5 + 100);
    await a.repo.createFood(
      meal: MealType.lunch,
      name: '=HYPERLINK("http://x")',
      grams: 100,
      nutrition: const Nutrition(kcal: -5, protein: 1),
    );
    final f = await svc(a).exportCsv();
    expect(
      f.keys,
      containsAll([
        'water.csv',
        'weight.csv',
        'measurements.csv',
        'mood.csv',
        'sleep.csv',
        'workouts.csv',
        'workout_sets.csv',
        'food.csv',
        'goals.csv',
        'habits.csv',
        'habit_days.csv',
      ]),
    );
    final water = f['water.csv']!.trim().split('\n');
    expect(water.first, 'date,time,ml');
    expect(water[1], '2026-11-22,08:00,250');
    expect(f['food.csv'], contains('"\'=HYPERLINK(""http://x"")"'));
    expect(f['food.csv'], contains(',-5'));
  });

  test('BAK-11 ZIP holds the backup, csv and readme and restores', () async {
    await populate(a);
    final zip = await svc(a).exportZip();
    final names = ZipDecoder()
        .decodeBytes(zip)
        .files
        .map((f) => f.name)
        .toSet();
    expect(names, containsAll(['backup.json', 'README.txt', 'csv/water.csv']));
    await svc(b).restoreBytes(zip);
    expect(await dump(b), await dump(a));
  });

  test(
    'BAK-12 delete all empties the data and brings the catalogues back',
    () async {
      await populate(a);
      await svc(a).deleteAll();
      final d = await dump(a);
      expect(d['log'], isEmpty);
      expect(d['goal'], isEmpty);
      expect(d['habit'], isEmpty);
      expect(d['food'], isNotEmpty);
      expect(d['exercise'], isNotEmpty);
    },
  );
}
