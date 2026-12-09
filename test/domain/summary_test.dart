import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/domain/summary.dart';

DateTime t(int h) => DateTime.utc(2026, 11, 22, h);

void main() {
  test('TODAY-1 a day summary adds up water, food, sleep and activity', () {
    final s = DaySummary.of([
      WaterLog(id: 'a', createdAt: t(8), tzOffsetMinutes: 0, ml: 250),
      WaterLog(id: 'b', createdAt: t(9), tzOffsetMinutes: 0, ml: 500),
      FoodLog(
        id: 'c',
        createdAt: t(8),
        tzOffsetMinutes: 0,
        meal: MealType.lunch,
        name: 'Rice',
        grams: 100,
        nutrition: const Nutrition(kcal: 130, protein: 3),
      ),
      FoodLog(
        id: 'd',
        createdAt: t(9),
        tzOffsetMinutes: 0,
        meal: MealType.lunch,
        name: 'Dal',
        grams: 100,
        nutrition: const Nutrition(kcal: 120, protein: 9),
      ),
      SleepLog(
        id: 'e',
        createdAt: t(6),
        tzOffsetMinutes: 0,
        bedMinutes: 23 * 60 + 10,
        wakeMinutes: 6 * 60 + 30,
        quality: 4,
      ),
      WorkoutLog(
        id: 'f',
        createdAt: t(7),
        tzOffsetMinutes: 0,
        kind: WorkoutKind.walking,
        durationMin: 35,
        distanceKm: 3.5,
      ),
    ]);
    expect(s.waterMl, 750);
    expect(s.nutrition.kcal, 250);
    expect(s.nutrition.protein, 12);
    expect(s.sleepMinutes, 440);
    expect(s.activeMinutes, 35);
    expect(s.distanceKm, 3.5);
    expect(s.entries, 6);
  });

  test('TODAY-2 latest weight of the day and mean mood', () {
    final s = DaySummary.of([
      WeightLog(id: 'a', createdAt: t(7), tzOffsetMinutes: 0, kg: 95.4),
      WeightLog(id: 'b', createdAt: t(20), tzOffsetMinutes: 0, kg: 95.0),
      MoodLog(id: 'c', createdAt: t(8), tzOffsetMinutes: 0, level: 4),
      MoodLog(id: 'd', createdAt: t(18), tzOffsetMinutes: 0, level: 2),
    ]);
    expect(s.weightKg, 95.0);
    expect(s.moodLevel, 3);
  });

  test('TODAY-3 an empty day has no invented numbers', () {
    final s = DaySummary.of([]);
    expect(s.sleepMinutes, isNull);
    expect(s.weightKg, isNull);
    expect(s.moodLevel, isNull);
    expect(s.waterMl, 0);
  });

  test('TODAY-4 describeLog uses the chosen units', () {
    final w = WeightLog(id: 'a', createdAt: t(7), tzOffsetMinutes: 0, kg: 100);
    expect(describeLog(w).detail, '100 kg');
    expect(describeLog(w, imperial: true).detail, '220.5 lb');
  });
}
