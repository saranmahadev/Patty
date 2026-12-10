import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/database.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/health/hc_models.dart';
import 'package:patty/health/health_sync.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../support/fake_health.dart';
import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late AppSettings settings;
  late FakeHealthStore store;
  late HealthSync sync;

  setUp(() async {
    h = RepoHarness();
    settings = AppSettings.inMemory();
    store = FakeHealthStore();
    sync = HealthSync(
      h.db,
      h.repo,
      settings,
      store,
      debounce: const Duration(milliseconds: 5),
    );
  });
  tearDown(() async {
    sync.dispose();
    await h.close();
  });

  Future<void> writeOn([Set<HcType>? t]) =>
      settings.setHcWrite(t ?? HcType.values.toSet());
  Future<void> readOn([Set<HcType>? t]) =>
      settings.setHcRead(t ?? HcType.values.toSet());

  group('writing', () {
    test('HC-5 nothing is written while writing is off', () async {
      await h.repo.createWeight(80);
      await sync.pushPending();
      expect(store.written, isEmpty);
    });

    test('HC-5 a saved log is written once, with its own id', () async {
      await writeOn();
      final id = await h.repo.createWeight(80.5, bodyFatPct: 20);
      await sync.pushPending();
      expect(store.written.single.externalId, id);
      expect(store.written.single.kg, 80.5);
      await sync.pushPending();
      expect(store.written, hasLength(1), reason: 'idempotent');
    });

    test('HC-5 only the types switched on are written', () async {
      await writeOn({HcType.water});
      await h.repo.createWeight(80);
      await h.repo.createWater(250);
      await h.repo.createMood(4);
      await sync.pushPending();
      expect(store.written.map((r) => r.type), [HcType.water]);
    });

    test('HC-5 an edit writes a new version', () async {
      await writeOn();
      final id = await h.repo.createWeight(80);
      await sync.pushPending();
      h.now = h.now.add(const Duration(minutes: 5));
      await h.repo.updateWeight(id, 79);
      await sync.pushPending();
      expect(store.written, hasLength(2));
      expect(store.written.last.kg, 79);
      expect(store.written.last.version > store.written.first.version, isTrue);
    });

    test('HC-6 trash removes the record and restore writes it again', () async {
      await writeOn();
      final id = await h.repo.createWater(250);
      await sync.pushPending();
      await h.repo.softDelete(id);
      await sync.pushPending();
      expect(store.deleted, [id]);
      expect(store.records, isEmpty);
      await h.repo.restore(id);
      await sync.pushPending();
      expect(store.records.single.externalId, id);
    });

    test('HC-18 a save is written automatically without asking', () async {
      await writeOn();
      sync.start();
      await h.repo.createWater(300);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(store.written.single.ml, 300);
    });

    test(
      'HC-18 no write while the app is not allowed or unavailable',
      () async {
        await writeOn();
        store.avail = HcAvailability.notInstalled;
        await h.repo.createWater(300);
        await sync.syncNow();
        expect(store.written, isEmpty);
      },
    );
  });

  group('reading', () {
    final recent = DateTime.utc(2026, 11, 20, 7);

    test('HC-8 nothing is read while reading is off', () async {
      store.records.add(foreignWeight('a', recent, 82));
      await sync.syncNow();
      expect(await sync.incoming(), isEmpty);
    });

    test('HC-9 incoming records wait in the inbox and count nowhere', () async {
      await readOn();
      store.records.add(foreignWeight('a', recent, 82));
      await sync.syncNow();
      final items = await sync.incoming();
      expect(items.single.record.kg, 82);
      expect(await h.repo.latestOf(LogType.weight), isNull);
      expect(await sync.watchPending().first, 1);
    });

    test('HC-8 only the last 30 days are read', () async {
      await readOn();
      store.records.add(foreignWeight('old', DateTime.utc(2026, 9, 1), 90));
      store.records.add(foreignWeight('new', recent, 82));
      await sync.syncNow();
      expect((await sync.incoming()).map((e) => e.record.externalId), ['new']);
    });

    test('HC-7 HC-9 Patty\'s own records are never read back', () async {
      await readOn();
      await writeOn();
      await h.repo.createWeight(80);
      await sync.syncNow();
      expect(await sync.incoming(), isEmpty);
      store.records.add(
        foreignWeight('z', recent, 70, origin: store.ownPackage),
      );
      await sync.syncNow();
      expect(await sync.incoming(), isEmpty);
    });

    test('HC-7 HC-10 HC-15 accept makes a log marked as imported, never written back', () async {
      await readOn();
      await writeOn();
      store.records.add(foreignWeight('a', recent, 82, fat: 21));
      await sync.syncNow();
      final id = await sync.accept((await sync.incoming()).single.id);
      final log = await h.repo.getById(id!) as WeightLog;
      expect([log.kg, log.bodyFatPct], [82, 21]);
      expect(await sync.sourcesFor([id]), {id: 'Scale app'});
      expect(await sync.incoming(), isEmpty);
      await sync.syncNow();
      expect(store.written, isEmpty);
    });

    test('HC-8 HC-10 a record is never offered again once seen', () async {
      await readOn();
      store.records.add(foreignWeight('a', recent, 82));
      store.records.add(foreignWeight('b', recent, 83));
      await sync.syncNow();
      final items = await sync.incoming();
      await sync.accept(items.first.id);
      await sync.skip(items.last.id);
      await sync.syncNow();
      expect(await sync.incoming(), isEmpty);
      expect((await h.repo.all(types: {LogType.weight})), hasLength(1));
    });

    test('HC-10 every kind of record can be accepted', () async {
      await readOn();
      final t = DateTime.utc(2026, 11, 21, 7);
      store.records.addAll([
        HcRecord(
          type: HcType.water,
          externalId: 'w',
          origin: 'o',
          start: t,
          end: t.add(const Duration(minutes: 1)),
          ml: 300,
        ),
        HcRecord(
          type: HcType.sleep,
          externalId: 's',
          origin: 'o',
          start: DateTime.utc(2026, 11, 20, 23),
          end: t,
        ),
        HcRecord(
          type: HcType.workout,
          externalId: 'k',
          origin: 'o',
          start: t,
          end: t.add(const Duration(minutes: 40)),
          kind: WorkoutKind.running,
          distanceKm: 6,
        ),
        HcRecord(
          type: HcType.food,
          externalId: 'f',
          origin: 'o',
          start: t,
          end: t.add(const Duration(minutes: 1)),
          meal: MealType.breakfast,
          name: 'Oats',
          nutrition: const Nutrition(kcal: 200),
        ),
      ]);
      await sync.syncNow();
      expect(await sync.acceptAllNew(), 4);
      final logs = await h.repo.all();
      expect(logs.whereType<WaterLog>().single.ml, 300);
      final sleep = logs.whereType<SleepLog>().single;
      expect([sleep.bedMinutes, sleep.wakeMinutes], [23 * 60, 7 * 60]);
      final w = logs.whereType<WorkoutLog>().single;
      expect(
        [w.durationMin, w.distanceKm, w.kind],
        [40, 6, WorkoutKind.running],
      );
      expect(logs.whereType<FoodLog>().single.name, 'Oats');
    });
  });

  group('who wins', () {
    final recent = DateTime.utc(2026, 11, 22, 7, 55);

    Future<IncomingItem> dup() async {
      await readOn();
      await h.repo.createWeight(80); // 08:00
      store.records.add(foreignWeight('a', recent, 81));
      await sync.syncNow();
      final item = (await sync.incoming()).single;
      expect(item.duplicate, isNotNull);
      return item;
    }

    test('HC-11 Keep mine leaves my log and drops theirs', () async {
      final item = await dup();
      await sync.resolve(item.id, DuplicateChoice.keepMine);
      final all = await h.repo.all(types: {LogType.weight});
      expect((all.single as WeightLog).kg, 80);
      expect(await sync.incoming(), isEmpty);
    });

    test('HC-11 Use theirs moves mine to Trash and adds theirs', () async {
      final item = await dup();
      await sync.resolve(item.id, DuplicateChoice.useTheirs);
      final live = await h.repo.all(types: {LogType.weight});
      expect((live.single as WeightLog).kg, 81);
      final trash = await h.repo.watchTrash().first;
      expect((trash.single as WeightLog).kg, 80);
    });

    test('HC-11 Keep both keeps both', () async {
      final item = await dup();
      await sync.resolve(item.id, DuplicateChoice.keepBoth);
      expect(await h.repo.all(types: {LogType.weight}), hasLength(2));
    });

    test(
      'HC-12 a standing choice never settles a possible duplicate',
      () async {
        await settings.setHcRule('weight|com.scale.app', 'accept');
        final item = await dup();
        expect(item.isDuplicate, isTrue);
        expect(await h.repo.all(types: {LogType.weight}), hasLength(1));
      },
    );

    test(
      'HC-12 a standing choice settles records that are not duplicates',
      () async {
        await readOn();
        await settings.setHcRule('weight|com.scale.app', 'accept');
        await settings.setHcRule('water|com.scale.app', 'skip');
        store.records.add(
          foreignWeight('a', DateTime.utc(2026, 11, 20, 7), 82),
        );
        store.records.add(
          HcRecord(
            type: HcType.water,
            externalId: 'w',
            origin: 'com.scale.app',
            start: DateTime.utc(2026, 11, 20, 8),
            end: DateTime.utc(2026, 11, 20, 8, 1),
            ml: 250,
          ),
        );
        await sync.syncNow();
        expect(await sync.incoming(), isEmpty);
        expect(await h.repo.all(types: {LogType.weight}), hasLength(1));
        expect(await h.repo.all(types: {LogType.water}), isEmpty);
      },
    );

    test('HC-12 "always" on an item saves the standing choice', () async {
      await readOn();
      store.records.add(foreignWeight('a', DateTime.utc(2026, 11, 20, 7), 82));
      await sync.syncNow();
      await sync.accept((await sync.incoming()).single.id, remember: true);
      expect(settings.hcRules, {'weight|com.scale.app': 'accept'});
    });

    test('HC-14 deleting in Health Connect never deletes my log', () async {
      await readOn();
      store.records.add(foreignWeight('a', DateTime.utc(2026, 11, 20, 7), 82));
      await sync.syncNow();
      final id = await sync.accept((await sync.incoming()).single.id);
      store.records.clear();
      await sync.syncNow();
      expect(await h.repo.getById(id!), isNotNull);
    });
  });

  group('disconnect', () {
    test(
      'HC-16 disconnect turns everything off and can remove imports',
      () async {
        await readOn();
        await writeOn();
        store.records.add(
          foreignWeight('a', DateTime.utc(2026, 11, 20, 7), 82),
        );
        await sync.syncNow();
        final id = await sync.accept((await sync.incoming()).single.id);
        await h.repo.createWeight(79);
        await sync.disconnect(removeImported: true);
        expect(settings.hcRead, isEmpty);
        expect(settings.hcWrite, isEmpty);
        expect(settings.hcLastSyncMs, isNull);
        expect(await h.repo.getById(id!), isNull);
        expect(await h.repo.all(types: {LogType.weight}), hasLength(1));
      },
    );

    test('HC-16 disconnect can keep imported logs', () async {
      await readOn();
      store.records.add(foreignWeight('a', DateTime.utc(2026, 11, 20, 7), 82));
      await sync.syncNow();
      final id = await sync.accept((await sync.incoming()).single.id);
      await sync.disconnect(removeImported: false);
      expect(await h.repo.getById(id!), isNotNull);
    });

    test('HC-16 sync records the time of the last sync', () async {
      await readOn();
      await sync.syncNow();
      expect(settings.hcLastSyncMs, h.now.millisecondsSinceEpoch);
    });
  });

  group('data', () {
    test('HC-17 schema 3 upgrades in place and keeps old logs', () async {
      final dir = Directory.systemTemp.createTempSync('patty-mig3');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/p.db');
      final first = AppDatabase(NativeDatabase(file));
      await first.customStatement(
        "INSERT INTO log (id, type, created_at_ms, tz_offset_minutes, "
        "local_day) VALUES ('old', 'water', 1, 0, '2026-01-01')",
      );
      await first.customStatement(
        "INSERT INTO water_log (log_id, ml) VALUES ('old', 250)",
      );
      await first.close();
      final raw = sql.sqlite3.open(file.path);
      raw.execute('DROP TABLE hc_inbox');
      for (final c in [
        'source',
        'external_id',
        'external_origin',
        'hc_written_ms',
      ]) {
        raw.execute('ALTER TABLE log DROP COLUMN $c');
      }
      raw.execute('PRAGMA user_version = 2');
      raw.close();
      final upgraded = AppDatabase(NativeDatabase(file));
      final row =
          (await upgraded
                  .customSelect("SELECT * FROM log WHERE id = 'old'")
                  .get())
              .single
              .data;
      expect(row['source'], 'patty');
      expect(row['hc_written_ms'], isNull);
      final t = await upgraded
          .customSelect("SELECT name FROM sqlite_master WHERE name='hc_inbox'")
          .get();
      expect(t, hasLength(1));
      await upgraded.close();
    });
  });
}
