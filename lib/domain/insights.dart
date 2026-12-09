import 'package:intl/intl.dart';

import 'calc.dart';
import 'log.dart';
import 'range.dart';
import 'series.dart';

/// Cross-tracker observations. Each one describes a pattern in the user's
/// own logs and states how much data it rests on. None claims a cause.
enum InsightId {
  sleepMood,
  workoutMood,
  sleepConsistency,
  nutritionConsistency,
  weightActivity,
}

class Insight {
  const Insight(this.id, this.title, this.text, {required this.ready});
  final InsightId id;
  final String title;

  /// The observation, or what data is still missing when not [ready].
  final String text;
  final bool ready;
}

/// "little", "weak", "moderate" or "strong" for a correlation.
String strengthWord(double r) {
  final a = r.abs();
  if (a < 0.2) return 'little';
  if (a < 0.4) return 'weak';
  if (a < 0.6) return 'moderate';
  return 'strong';
}

const _pattern = 'This describes your logs, not a cause.';

Insight _need(InsightId id, String title, int min, String what, int have) =>
    Insight(id, title, 'Needs $min $what ($have so far).', ready: false);

String _r(double r) => r.toStringAsFixed(2);

/// Builds all five observations for the logs inside [range].
List<Insight> buildInsights(
  Iterable<Log> all,
  DayRange range, {
  required double kcalTarget,
}) {
  final logs = all
      .where(
        (l) =>
            l.deletedAt == null &&
            l.localDay.compareTo(range.from) >= 0 &&
            l.localDay.compareTo(range.to) <= 0,
      )
      .toList();
  return [
    _sleepMood(logs),
    _workoutMood(logs),
    _sleepConsistency(logs),
    _nutrition(logs, kcalTarget),
    _weightActivity(logs, range),
  ];
}

Insight _sleepMood(List<Log> logs) {
  const id = InsightId.sleepMood, title = 'Sleep and mood';
  final sleepH = <String, double>{};
  for (final l in logs.whereType<SleepLog>()) {
    sleepH[l.localDay] =
        (sleepH[l.localDay] ?? 0) +
        Calc.sleepMinutes(l.bedMinutes, l.wakeMinutes) / 60;
  }
  final mood = moodByDay(logs);
  final days = sleepH.keys.where(mood.containsKey).toList()..sort();
  if (days.length < 7) {
    return _need(
      id,
      title,
      7,
      'days with both sleep and mood logged',
      days.length,
    );
  }
  final r = Calc.correlation(
    [for (final d in days) sleepH[d]!],
    [for (final d in days) mood[d]!],
  );
  if (r == null || r.abs() < 0.2) {
    return Insight(
      id,
      title,
      'No clear link between sleep duration and mood across ${days.length} '
      'days. $_pattern',
      ready: true,
    );
  }
  final dir = r > 0 ? 'higher' : 'lower';
  return Insight(
    id,
    title,
    'On days with more sleep, mood tended to be $dir '
    '(a ${strengthWord(r)} pattern across ${days.length} days, r = ${_r(r)}). '
    '$_pattern',
    ready: true,
  );
}

Insight _workoutMood(List<Log> logs) {
  const id = InsightId.workoutMood, title = 'Workouts and mood';
  final mood = moodByDay(logs);
  final worked = logs.whereType<WorkoutLog>().map((l) => l.localDay).toSet();
  final on = [
    for (final e in mood.entries)
      if (worked.contains(e.key)) e.value,
  ];
  final off = [
    for (final e in mood.entries)
      if (!worked.contains(e.key)) e.value,
  ];
  if (on.length < 3 || off.length < 3) {
    return _need(
      id,
      title,
      3,
      'mood days with a workout and 3 without',
      on.length < off.length ? on.length : off.length,
    );
  }
  final a = Calc.mean(on)!, b = Calc.mean(off)!;
  final lead = (a - b).abs() < 0.2
      ? 'Mood averaged about the same'
      : 'Mood averaged';
  return Insight(
    id,
    title,
    '$lead ${a.toStringAsFixed(1)} on workout days and '
    '${b.toStringAsFixed(1)} on other days (${on.length} and ${off.length} '
    'days). $_pattern',
    ready: true,
  );
}

Insight _sleepConsistency(List<Log> logs) {
  const id = InsightId.sleepConsistency, title = 'Sleep consistency';
  final beds = [for (final l in logs.whereType<SleepLog>()) l.bedMinutes];
  if (beds.length < 5) {
    return _need(id, title, 5, 'nights of sleep', beds.length);
  }
  final spread = Calc.bedtimeSpreadMinutes(beds).round();
  return Insight(
    id,
    title,
    'Bedtime varied by about $spread minutes across ${beds.length} nights.',
    ready: true,
  );
}

Insight _nutrition(List<Log> logs, double target) {
  const id = InsightId.nutritionConsistency, title = 'Nutrition consistency';
  final byDay = <String, double>{};
  for (final l in logs.whereType<FoodLog>()) {
    byDay[l.localDay] = (byDay[l.localDay] ?? 0) + l.nutrition.kcal;
  }
  if (byDay.length < 5) {
    return _need(id, title, 5, 'days with food logged', byDay.length);
  }
  final within = byDay.values
      .where((v) => (v - target).abs() <= target * 0.10)
      .length;
  final t = NumberFormat.decimalPattern().format(target.round());
  return Insight(
    id,
    title,
    'Calories were within 10% of your $t kcal target on $within of '
    '${byDay.length} logged days.',
    ready: true,
  );
}

Insight _weightActivity(List<Log> logs, DayRange range) {
  const id = InsightId.weightActivity, title = 'Weight and activity';
  final byWeek = <String, List<double>>{};
  for (final e in weightByDay(logs).entries) {
    (byWeek[weekStart(e.key)] ??= []).add(e.value);
  }
  final sessions = <String, int>{};
  for (final l in logs.whereType<WorkoutLog>()) {
    final w = weekStart(l.localDay);
    sessions[w] = (sessions[w] ?? 0) + 1;
  }
  final weeks = byWeek.keys.toList()..sort();
  final change = <double>[], count = <double>[];
  for (var i = 1; i < weeks.length; i++) {
    if (weeks[i] != addDays(weeks[i - 1], 7)) continue;
    change.add(
      Calc.mean(byWeek[weeks[i]]!)! - Calc.mean(byWeek[weeks[i - 1]]!)!,
    );
    count.add((sessions[weeks[i]] ?? 0).toDouble());
  }
  if (change.length < 4) {
    return _need(
      id,
      title,
      4,
      'weeks with a weigh-in the week before',
      change.length,
    );
  }
  final r = Calc.correlation(count, change);
  if (r == null || r.abs() < 0.2) {
    return Insight(
      id,
      title,
      'No clear link between weekly workouts and weight change across '
      '${change.length} weeks. $_pattern',
      ready: true,
    );
  }
  final dir = r < 0 ? 'fall more' : 'rise more';
  return Insight(
    id,
    title,
    'In weeks with more workouts, weight tended to $dir '
    '(a ${strengthWord(r)} pattern across ${change.length} weeks, '
    'r = ${_r(r)}). $_pattern',
    ready: true,
  );
}
