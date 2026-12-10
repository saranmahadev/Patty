import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';

import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  setUp(() => h = RepoHarness());
  tearDown(() => h.close());

  test('DATA-1 creates and reads each tracker log', () async {
    await h.repo.createWater(250);
    await h.repo.createWeight(95.2, bodyFatPct: 24, note: ' morning ');
    await h.repo.createMeasurement('waist', 96.5);
    await h.repo.createMood(4, energy: 3, stress: 2, note: 'good');
    await h.repo.createSleep(
      bedMinutes: 23 * 60 + 10,
      wakeMinutes: 6 * 60 + 30,
      wake: h.now,
      quality: 4,
    );
    await h.repo.createWorkout(
      kind: WorkoutKind.walking,
      durationMin: 35,
      distanceKm: 3.5,
    );
    await h.repo.createFood(
      meal: MealType.breakfast,
      name: 'Oats',
      grams: 40,
      nutrition: const Nutrition(kcal: 150, protein: 5),
    );
    final all = await h.repo.all();
    expect(all.map((l) => l.type).toSet(), LogType.values.toSet());
    final w = all.whereType<WeightLog>().single;
    expect(w.kg, 95.2);
    expect(w.note, 'morning');
    expect(all.whereType<WorkoutLog>().single.distanceKm, 3.5);
  });

  test('DATA-2 validation rejects bad input', () async {
    expect(() => h.repo.createWater(0), throwsArgumentError);
    expect(() => h.repo.createWeight(-1), throwsArgumentError);
    expect(() => h.repo.createMood(6), throwsArgumentError);
    expect(() => h.repo.createMood(3, stress: 0), throwsArgumentError);
    expect(
      () => h.repo.createFood(
        meal: MealType.lunch,
        name: ' ',
        grams: 10,
        nutrition: Nutrition.zero,
      ),
      throwsArgumentError,
    );
  });

  test('DATA-3 local day keeps the offset it was made in', () async {
    final tz = RepoHarness(
      start: DateTime.utc(2026, 11, 22, 23, 50),
      offset: const Duration(hours: 5, minutes: 30),
    );
    addTearDown(tz.close);
    await tz.repo.createWater(250);
    final l = (await tz.repo.all()).single;
    expect(l.localDay, '2026-11-23');
    expect(l.tzOffsetMinutes, 330);
  });

  test('DATA-4 watchDay streams only that day and only live logs', () async {
    await h.repo.createWater(250);
    h.now = DateTime.utc(2026, 11, 23, 8);
    final id = await h.repo.createWater(500);
    final stream = h.repo.watchDay('2026-11-23');
    expect((await stream.first).length, 1);
    await h.repo.softDelete(id);
    expect(await h.repo.between('2026-11-23', '2026-11-23'), isEmpty);
  });

  test('DATA-5 edit sets editedAt and updates detail', () async {
    final id = await h.repo.createWater(250);
    h.now = h.now.add(const Duration(minutes: 5));
    await h.repo.updateWater(id, 300);
    final l = await h.repo.getById(id) as WaterLog;
    expect(l.ml, 300);
    expect(l.editedAt, h.now);
  });

  test('DATA-6 trash: soft delete, restore, purge after 30 days', () async {
    final id = await h.repo.createWater(250);
    await h.repo.softDelete(id);
    expect(await h.repo.all(), isEmpty);
    expect((await h.repo.watchTrash().first).single.id, id);
    await h.repo.restore(id);
    expect(await h.repo.all(), hasLength(1));
    await h.repo.softDelete(id);
    h.now = h.now.add(const Duration(days: 29));
    expect(await h.repo.purgeExpired(), 0);
    h.now = h.now.add(const Duration(days: 2));
    expect(await h.repo.purgeExpired(), 1);
    expect(await h.repo.getById(id), isNull);
  });

  test(
    'DATA-7 workout sets round-trip in order and are replaced on edit',
    () async {
      final id = await h.repo.createWorkout(
        kind: WorkoutKind.strength,
        durationMin: 50,
        sets: const [
          WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 60),
          WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 62.5),
        ],
      );
      var w = await h.repo.getById(id) as WorkoutLog;
      expect(w.sets.map((s) => s.weightKg), [60, 62.5]);
      await h.repo.updateWorkout(
        id,
        kind: WorkoutKind.strength,
        durationMin: 50,
        sets: const [WorkoutSet(exercise: 'Bench', reps: 8, weightKg: 40)],
      );
      w = await h.repo.getById(id) as WorkoutLog;
      expect(w.sets.single.exercise, 'Bench');
    },
  );

  test('DATA-8 backdating moves the local day', () async {
    final id = await h.repo.createWater(250);
    await h.repo.setCreatedAt(id, DateTime.utc(2026, 11, 20, 9));
    expect((await h.repo.getById(id))!.localDay, '2026-11-20');
  });

  test('DATA-9 deleting a log removes its detail rows (cascade)', () async {
    final id = await h.repo.createWeight(80);
    await h.repo.deletePermanently(id);
    expect(await h.db.select(h.db.weightLogs).get(), isEmpty);
  });

  test('DATA-10 activeDays lists the trackers used per day', () async {
    await h.repo.createWater(250);
    await h.repo.createMood(3);
    final m = await h.repo.watchActiveDays('2026-11-01', '2026-11-30').first;
    expect(m['2026-11-22'], {LogType.water, LogType.mood});
  });
}
