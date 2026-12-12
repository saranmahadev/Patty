import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/range.dart';
import '../domain/summary.dart';
import '../domain/units.dart';

/// The one-line figure shown on each Trackers row, from logs in a window.
/// Keys are the tracker keys ("body", "nutrition", ...).
Map<String, String> trackerFigures(
  Iterable<Log> logs, {
  required String today,
  required bool imperial,
  required int waterTargetMl,
}) {
  const none = 'Nothing yet';
  final sorted = [...logs]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  T? latest<T extends Log>() => sorted.whereType<T>().firstOrNull;

  final w = latest<WeightLog>();
  final s = latest<SleepLog>();
  final m = latest<MoodLog>();
  final day = DaySummary.of(sorted.where((l) => l.localDay == today));
  final weekFrom = addDays(today, -6);
  final sessions = sorted
      .whereType<WorkoutLog>()
      .where((l) => l.localDay.compareTo(weekFrom) >= 0)
      .length;
  final foodToday = sorted.whereType<FoodLog>().any((l) => l.localDay == today);
  final waterToday = sorted.whereType<WaterLog>().any(
    (l) => l.localDay == today,
  );
  return {
    'body': w == null
        ? none
        : '${Units.num1(Units.kgToDisplay(w.kg, imperial: imperial))} '
              '${Units.weightUnit(imperial)}',
    'nutrition': foodToday ? '${day.nutrition.kcal.round()} kcal today' : none,
    'water': waterToday
        ? '${Units.waterText(day.waterMl, imperial: imperial)} of '
              '${Units.waterText(waterTargetMl, imperial: imperial)}'
        : none,
    'sleep': s == null
        ? none
        : Units.duration(Calc.sleepMinutes(s.bedMinutes, s.wakeMinutes)),
    'workout': sessions == 0
        ? none
        : '$sessions ${sessions == 1 ? 'session' : 'sessions'} this week',
    'mood': m == null ? none : moodLabels[m.level - 1],
  };
}
