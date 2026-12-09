import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/calc.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/domain/range.dart';
import 'package:patty/domain/workout_stats.dart';

WorkoutLog w(
  int day,
  int min, {
  WorkoutKind kind = WorkoutKind.walking,
  double? km,
  List<WorkoutSet> sets = const [],
}) => WorkoutLog(
  id: 'w$day$min',
  createdAt: DateTime.utc(2026, 11, day, 8),
  tzOffsetMinutes: 0,
  kind: kind,
  durationMin: min,
  distanceKm: km,
  sets: sets,
);

void main() {
  test('SLP-1 bedtime spread treats after-midnight times as continuous', () {
    expect(Calc.bedtimeSpreadMinutes([23 * 60 + 30, 30]), closeTo(30, 1e-9));
    expect(Calc.bedtimeSpreadMinutes([23 * 60, 23 * 60]), 0);
    expect(Calc.bedtimeAxis(30), 1470);
    expect(Calc.bedtimeAxis(22 * 60), 1320);
  });

  test(
    'WRK-1 weeks give sessions, minutes and distance, including empty weeks',
    () {
      final weeks = workoutWeeks([
        w(16, 30, km: 3), // Mon 16th
        w(18, 40, km: 4),
        w(24, 60), // following week
      ], const DayRange('2026-11-16', '2026-11-30'));
      expect(weeks.map((x) => x.sessions), [2, 1, 0]);
      expect(weeks.first.minutes, 70);
      expect(weeks.first.distanceKm, 7);
      expect(activeDays([w(16, 30), w(16, 20), w(17, 10)]), 2);
    },
  );

  test('WRK-2 pace, strength volume and progression', () {
    expect(paceOf(w(16, 35, km: 3.5)), 10);
    expect(paceOf(w(16, 35)), isNull);
    expect(paceText(6.5), '6:30 /km');
    expect(paceText(5.999), '6:00 /km');
    final s = w(
      16,
      50,
      kind: WorkoutKind.strength,
      sets: const [
        WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 60),
        WorkoutSet(exercise: 'Squat', reps: 5, weightKg: 62.5),
        WorkoutSet(exercise: 'Bench', reps: 8, weightKg: 40),
      ],
    );
    expect(sessionVolume(s), 300 + 312.5 + 320);
    expect(topWeightByDay([s], 'Squat'), {'2026-11-16': 62.5});
    expect(exercisesUsed([s]).first, 'Squat');
  });

  test('SLP-2 local time converts to UTC with the offset', () {
    expect(
      localToUtc('2026-11-22', 6 * 60 + 30, 330),
      DateTime.utc(2026, 11, 22, 1, 0),
    );
    expect(localToUtc('2026-11-22', 30, 0), DateTime.utc(2026, 11, 22, 0, 30));
  });
}
