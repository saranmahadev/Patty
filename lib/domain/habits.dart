import 'calc.dart';
import 'log.dart';
import 'range.dart';

enum HabitState { done, skipped }

class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.category,
    required this.startDate,
    this.timesPerWeek = 7,
    this.reminderMinutes,
    this.archived = false,
  });

  final String id, name, icon, category, startDate;
  final int timesPerWeek; // 7 = every day
  final int? reminderMinutes;
  final bool archived;

  bool get daily => timesPerWeek >= 7;

  String get frequencyLabel => daily ? 'Daily' : '$timesPerWeek times a week';
}

class HabitStats {
  const HabitStats({
    required this.current,
    required this.longest,
    required this.totalDone,
    required this.weekRate,
    required this.monthRate,
    required this.unit,
  });

  /// Streak lengths, in days for daily habits and weeks for weekly ones.
  final int current, longest;
  final int totalDone;
  final double weekRate, monthRate;
  final String unit; // 'days' | 'weeks'
}

int _idx(String day) => parseDay(day).difference(DateTime.utc(2000)).inDays;

/// Streaks and rates from the habit's day records. A skipped day is neutral;
/// an unfinished today (or this week) never breaks a streak, and the longest
/// streak is kept after one breaks.
HabitStats habitStats(Habit h, Map<String, HabitState> days, String today) {
  final done = {
    for (final e in days.entries)
      if (e.value == HabitState.done) e.key,
  };
  final skipped = {
    for (final e in days.entries)
      if (e.value == HabitState.skipped) e.key,
  };
  final week = weekStart(today);
  final weekDone = done.where((d) => d.compareTo(week) >= 0).length;

  int current, longest;
  String unit;
  if (h.daily) {
    final s = Calc.streak(
      {for (final d in done) _idx(d)},
      {for (final d in skipped) _idx(d)},
      _idx(today),
    );
    current = s.current;
    longest = s.longest;
    unit = 'days';
    final elapsed = _idx(today) - _idx(week) + 1;
    final weekSkipped = skipped.where((d) => d.compareTo(week) >= 0).length;
    final wk = Calc.completionRate(weekDone, elapsed, weekSkipped);
    final from = h.startDate.compareTo(addDays(today, -29)) > 0
        ? h.startDate
        : addDays(today, -29);
    final span = from.compareTo(today) > 0 ? 0 : _idx(today) - _idx(from) + 1;
    final md = done.where((d) => d.compareTo(from) >= 0).length;
    final ms = skipped.where((d) => d.compareTo(from) >= 0).length;
    return HabitStats(
      current: current,
      longest: longest,
      totalDone: done.length,
      weekRate: wk,
      monthRate: Calc.completionRate(md, span, ms),
      unit: unit,
    );
  }

  // Weekly habit: a week counts when it reached timesPerWeek.
  final perWeek = <int, int>{};
  for (final d in done) {
    final w = _idx(weekStart(d)) ~/ 7;
    perWeek[w] = (perWeek[w] ?? 0) + 1;
  }
  final thisW = _idx(week) ~/ 7;
  final firstW = perWeek.isEmpty
      ? thisW
      : perWeek.keys.reduce((a, b) => a < b ? a : b);
  var run = 0, best = 0;
  for (var w = firstW; w <= thisW; w++) {
    if ((perWeek[w] ?? 0) >= h.timesPerWeek) {
      run++;
      if (run > best) best = run;
    } else if (w != thisW) {
      run = 0;
    }
  }
  final from = h.startDate.compareTo(addDays(today, -29)) > 0
      ? h.startDate
      : addDays(today, -29);
  final span = from.compareTo(today) > 0 ? 0 : _idx(today) - _idx(from) + 1;
  final expected = (span / 7 * h.timesPerWeek).ceil();
  final md = done.where((d) => d.compareTo(from) >= 0).length;
  return HabitStats(
    current: run,
    longest: best,
    totalDone: done.length,
    weekRate: (weekDone / h.timesPerWeek).clamp(0.0, 1.0),
    monthRate: Calc.completionRate(md > expected ? expected : md, expected, 0),
    unit: 'weeks',
  );
}

/// One cell of the month calendar.
enum CalendarCell { done, skipped, missed, pending, beforeStart }

CalendarCell cellFor(Habit h, String day, String today, HabitState? s) {
  if (day.compareTo(h.startDate) < 0) return CalendarCell.beforeStart;
  if (s == HabitState.done) return CalendarCell.done;
  if (s == HabitState.skipped) return CalendarCell.skipped;
  if (day.compareTo(today) >= 0) return CalendarCell.pending;
  return CalendarCell.missed;
}
