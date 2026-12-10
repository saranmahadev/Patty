import 'calc.dart';
import 'log.dart';
import 'log_type.dart';
import 'range.dart';

class WorkoutWeek {
  const WorkoutWeek(
    this.weekStart,
    this.sessions,
    this.minutes,
    this.distanceKm,
  );
  final String weekStart;
  final int sessions, minutes;
  final double distanceKm;
}

/// Sessions, minutes and distance per Monday-start week, oldest first,
/// including empty weeks inside [range].
List<WorkoutWeek> workoutWeeks(Iterable<Log> logs, DayRange range) {
  final by = <String, List<WorkoutLog>>{};
  for (final l in logs.whereType<WorkoutLog>()) {
    (by[weekStart(l.localDay)] ??= []).add(l);
  }
  final out = <WorkoutWeek>[];
  var w = weekStart(range.from);
  final last = weekStart(range.to);
  while (w.compareTo(last) <= 0) {
    final ls = by[w] ?? const <WorkoutLog>[];
    out.add(
      WorkoutWeek(
        w,
        ls.length,
        ls.fold(0, (a, l) => a + l.durationMin),
        ls.fold(0.0, (a, l) => a + (l.distanceKm ?? 0)),
      ),
    );
    w = addDays(w, 7);
  }
  return out;
}

/// Number of distinct days with at least one workout.
int activeDays(Iterable<Log> logs) =>
    logs.whereType<WorkoutLog>().map((l) => l.localDay).toSet().length;

/// Pace in minutes per km for a cardio session, or null.
double? paceOf(WorkoutLog l) => l.distanceKm == null
    ? null
    : Calc.paceMinPerKm(l.durationMin.toDouble(), l.distanceKm!);

/// "6:30 /km" style text for a pace in minutes per km.
String paceText(double minPerKm) {
  var m = minPerKm.floor();
  var s = ((minPerKm - m) * 60).round();
  if (s == 60) {
    m++;
    s = 0;
  }
  return '$m:${s.toString().padLeft(2, '0')} /km';
}

/// Strength volume (sum of reps x weight) of one session.
double sessionVolume(WorkoutLog l) =>
    Calc.volume(l.sets.map((s) => (reps: s.reps, weight: s.weightKg)));

/// Heaviest weight lifted for [exercise] per day.
Map<String, double> topWeightByDay(Iterable<Log> logs, String exercise) {
  final m = <String, double>{};
  for (final l in logs.whereType<WorkoutLog>()) {
    for (final s in l.sets.where((s) => s.exercise == exercise)) {
      final cur = m[l.localDay];
      if (cur == null || s.weightKg > cur) m[l.localDay] = s.weightKg;
    }
  }
  return m;
}

/// Exercises that appear in logged sets, most used first.
List<String> exercisesUsed(Iterable<Log> logs) {
  final c = <String, int>{};
  for (final l in logs.whereType<WorkoutLog>()) {
    for (final s in l.sets) {
      c[s.exercise] = (c[s.exercise] ?? 0) + 1;
    }
  }
  final keys = c.keys.toList()..sort((a, b) => c[b]!.compareTo(c[a]!));
  return keys;
}

/// Wake or bed time as a UTC instant, from a local day and minutes since
/// midnight, using the offset in minutes the user is in.
DateTime localToUtc(String day, int minutes, int offsetMinutes) {
  final d = parseDay(day);
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).add(Duration(minutes: minutes - offsetMinutes));
}

bool isStrength(WorkoutKind k) => k == WorkoutKind.strength;
