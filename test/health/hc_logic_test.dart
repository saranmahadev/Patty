import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/health/hc_duplicates.dart';
import 'package:patty/health/hc_mapper.dart';
import 'package:patty/health/hc_models.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/fake_health.dart';

final t0 = DateTime.utc(2026, 11, 22, 8);

void main() {
  group('mapper', () {
    test('HC-4 each log type maps to its record', () {
      final w = HcMapper.fromLog(
        WeightLog(
          id: 'w',
          createdAt: t0,
          tzOffsetMinutes: 0,
          kg: 80.5,
          bodyFatPct: 20,
        ),
        1,
      )!;
      expect(
        [w.type, w.externalId, w.kg, w.bodyFatPct, w.start, w.version],
        [HcType.weight, 'w', 80.5, 20.0, t0, 1],
      );
      final water = HcMapper.fromLog(
        WaterLog(id: 'x', createdAt: t0, tzOffsetMinutes: 0, ml: 250),
        1,
      )!;
      expect(water.ml, 250);
      expect(water.end.difference(water.start), const Duration(minutes: 1));
      final sleep = HcMapper.fromLog(
        SleepLog(
          id: 's',
          createdAt: DateTime.utc(2026, 11, 22, 7),
          tzOffsetMinutes: 0,
          bedMinutes: 23 * 60,
          wakeMinutes: 7 * 60,
        ),
        1,
      )!;
      expect(sleep.start, DateTime.utc(2026, 11, 21, 23));
      expect(sleep.end, DateTime.utc(2026, 11, 22, 7));
      final work = HcMapper.fromLog(
        WorkoutLog(
          id: 'k',
          createdAt: t0,
          tzOffsetMinutes: 0,
          kind: WorkoutKind.walking,
          durationMin: 35,
          distanceKm: 3.2,
        ),
        1,
      )!;
      expect(work.end.difference(work.start), const Duration(minutes: 35));
      expect([work.kind, work.distanceKm], [WorkoutKind.walking, 3.2]);
      final food = HcMapper.fromLog(
        FoodLog(
          id: 'f',
          createdAt: t0,
          tzOffsetMinutes: 0,
          meal: MealType.lunch,
          name: 'Oats',
          grams: 40,
          nutrition: const Nutrition(kcal: 150, protein: 5),
        ),
        1,
      )!;
      expect(
        [food.name, food.meal, food.nutrition!.kcal],
        ['Oats', MealType.lunch, 150.0],
      );
    });

    test('HC-4 mood is never sent', () {
      expect(
        HcMapper.fromLog(
          MoodLog(id: 'm', createdAt: t0, tzOffsetMinutes: 0, level: 4),
          1,
        ),
        isNull,
      );
    });

    test('records survive being stored as JSON', () {
      final r = foreignWeight('a', t0, 82.4, fat: 21);
      final back = HcRecord.fromJson(r.toJson());
      expect(
        [back.externalId, back.kg, back.bodyFatPct, back.origin],
        ['a', 82.4, 21.0, 'com.scale.app'],
      );
    });
  });

  group('duplicates', () {
    WeightLog mine(DateTime at, double kg) =>
        WeightLog(id: 'mine', createdAt: at, tzOffsetMinutes: 0, kg: kg);

    test('HC-13 weight within ten minutes', () {
      final r = foreignWeight('a', t0, 80);
      expect(
        HcDuplicates.find(r, [
          mine(t0.add(const Duration(minutes: 9)), 80),
        ])?.id,
        'mine',
      );
      expect(
        HcDuplicates.find(r, [mine(t0.add(const Duration(minutes: 11)), 80)]),
        isNull,
      );
    });

    test('HC-13 water needs the same minute and amount', () {
      final r = HcRecord(
        type: HcType.water,
        externalId: 'w',
        origin: 'o',
        start: t0,
        end: t0.add(const Duration(minutes: 1)),
        ml: 250,
      );
      WaterLog w(DateTime at, int ml) =>
          WaterLog(id: 'x', createdAt: at, tzOffsetMinutes: 0, ml: ml);
      expect(
        HcDuplicates.find(r, [w(t0.add(const Duration(seconds: 30)), 250)]),
        isNotNull,
      );
      expect(HcDuplicates.find(r, [w(t0, 300)]), isNull);
      expect(
        HcDuplicates.find(r, [w(t0.add(const Duration(minutes: 3)), 250)]),
        isNull,
      );
    });

    test('HC-13 sleep and workouts need an overlap of over half', () {
      final r = HcRecord(
        type: HcType.sleep,
        externalId: 's',
        origin: 'o',
        start: DateTime.utc(2026, 11, 21, 23),
        end: DateTime.utc(2026, 11, 22, 7),
      );
      SleepLog s(int bed, int wake) => SleepLog(
        id: 'x',
        createdAt: DateTime.utc(2026, 11, 22, wake ~/ 60),
        tzOffsetMinutes: 0,
        bedMinutes: bed,
        wakeMinutes: wake,
      );
      expect(HcDuplicates.find(r, [s(23 * 60 + 30, 7 * 60)]), isNotNull);
      expect(HcDuplicates.find(r, [s(5 * 60, 7 * 60)]), isNull);
      final run = HcRecord(
        type: HcType.workout,
        externalId: 'k',
        origin: 'o',
        start: t0,
        end: t0.add(const Duration(minutes: 30)),
        kind: WorkoutKind.running,
      );
      WorkoutLog k(int offsetMin, int dur) => WorkoutLog(
        id: 'x',
        createdAt: t0.add(Duration(minutes: offsetMin)),
        tzOffsetMinutes: 0,
        kind: WorkoutKind.running,
        durationMin: dur,
      );
      expect(HcDuplicates.find(run, [k(5, 30)]), isNotNull);
      expect(HcDuplicates.find(run, [k(25, 30)]), isNull);
    });

    test('HC-13 food within five minutes with equal energy', () {
      final r = HcRecord(
        type: HcType.food,
        externalId: 'f',
        origin: 'o',
        start: t0,
        end: t0.add(const Duration(minutes: 1)),
        meal: MealType.lunch,
        nutrition: const Nutrition(kcal: 300),
      );
      FoodLog f(int min, double kcal) => FoodLog(
        id: 'x',
        createdAt: t0.add(Duration(minutes: min)),
        tzOffsetMinutes: 0,
        meal: MealType.lunch,
        name: 'a',
        grams: 1,
        nutrition: Nutrition(kcal: kcal),
      );
      expect(HcDuplicates.find(r, [f(4, 300)]), isNotNull);
      expect(HcDuplicates.find(r, [f(4, 350)]), isNull);
      expect(HcDuplicates.find(r, [f(6, 300)]), isNull);
    });
  });

  group('settings', () {
    test('HC-1 everything is off by default', () {
      final s = AppSettings.inMemory();
      expect(s.hcRead, isEmpty);
      expect(s.hcWrite, isEmpty);
      expect(s.hcRules, isEmpty);
    });

    test(
      'HC-12 HC-17 switches and standing choices are kept and travel',
      () async {
        final s = AppSettings.inMemory();
        await s.setHcRead({HcType.weight, HcType.water});
        await s.setHcWrite({HcType.weight});
        await s.setHcRule('weight|com.scale.app', 'accept');
        await s.setHcLastSync(123);
        final b = AppSettings.inMemory();
        await b.restoreFrom(s.toJson());
        expect(b.hcRead, {HcType.weight, HcType.water});
        expect(b.hcWrite, {HcType.weight});
        expect(b.hcRules, {'weight|com.scale.app': 'accept'});
        expect(b.hcLastSyncMs, 123);
        await b.setHcRule('weight|com.scale.app', null);
        expect(b.hcRules, isEmpty);
        await b.reset();
        expect(b.hcRead, isEmpty);
      },
    );
  });
}
