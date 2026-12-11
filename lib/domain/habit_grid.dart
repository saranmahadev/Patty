import 'habits.dart';
import 'range.dart';

/// What a cell of the year grid shows.
/// [none]: nothing is drawn (a day after today or before the habit began).
/// [level]: a done share, 0 (a quiet empty cell) to 4 (a full day, a circle).
/// [skipped]: an outlined cell; skipping never counts against anyone.
enum CellKind { none, level, skipped }

class GridCell {
  const GridCell(this.day, this.kind, {this.level = 0, this.isToday = false});
  final String day;
  final CellKind kind;
  final int level;
  final bool isToday;
}

class HabitGrid {
  const HabitGrid(this.weeks);

  /// 52 columns, Monday to Sunday, oldest first.
  final List<List<GridCell>> weeks;
}

typedef HabitDaysById = Map<String, Map<String, HabitState>>;

/// Habits that count in the "all habits" view: the ones still in use.
List<Habit> _active(List<Habit> hs) => [
  for (final h in hs)
    if (!h.archived) h,
];

String gridStart(String today, {int weeks = 52}) =>
    addDays(weekStart(today), -7 * (weeks - 1));

({CellKind kind, int level}) _all(
  List<Habit> hs,
  HabitDaysById days,
  String day,
) {
  var scheduled = 0, done = 0, skipped = 0, started = false;
  for (final h in hs) {
    if (day.compareTo(h.startDate) < 0) continue;
    started = true;
    final s = days[h.id]?[day];
    if (h.daily) {
      if (s == HabitState.skipped) {
        skipped++;
      } else {
        scheduled++;
        if (s == HabitState.done) done++;
      }
    } else if (s == HabitState.done) {
      scheduled++;
      done++;
    } else if (s == HabitState.skipped) {
      skipped++;
    }
  }
  if (!started) return (kind: CellKind.none, level: 0);
  if (scheduled == 0) {
    return skipped > 0
        ? (kind: CellKind.skipped, level: 0)
        : (kind: CellKind.level, level: 0);
  }
  final f = done / scheduled;
  final level = f == 0
      ? 0
      : f < .4
      ? 1
      : f < .7
      ? 2
      : f < 1
      ? 3
      : 4;
  return (kind: CellKind.level, level: level);
}

({CellKind kind, int level}) _one(Habit h, HabitDaysById days, String day) {
  if (day.compareTo(h.startDate) < 0) return (kind: CellKind.none, level: 0);
  return switch (days[h.id]?[day]) {
    HabitState.done => (kind: CellKind.level, level: 4),
    HabitState.skipped => (kind: CellKind.skipped, level: 0),
    null => (kind: CellKind.level, level: 0),
  };
}

({CellKind kind, int level}) _cell(
  List<Habit> hs,
  HabitDaysById days,
  String day,
  String? selected,
) {
  if (selected != null) {
    final h = hs.where((h) => h.id == selected).firstOrNull;
    return h == null ? (kind: CellKind.none, level: 0) : _one(h, days, day);
  }
  return _all(_active(hs), days, day);
}

HabitGrid buildGrid({
  required List<Habit> habits,
  required HabitDaysById days,
  required String today,
  String? selected,
  int weeks = 52,
}) {
  final first = gridStart(today, weeks: weeks);
  return HabitGrid([
    for (var w = 0; w < weeks; w++)
      [
        for (var d = 0; d < 7; d++)
          () {
            final day = addDays(first, w * 7 + d);
            if (day.compareTo(today) > 0) {
              return GridCell(day, CellKind.none);
            }
            final c = _cell(habits, days, day, selected);
            return GridCell(day, c.kind, level: c.level, isToday: day == today);
          }(),
      ],
  ]);
}

class GridStats {
  const GridStats({
    required this.current,
    required this.longest,
    required this.fullDays,
    required this.rate,
  });

  /// Streaks in days, days at full strength, and the share of the last 30
  /// days that were kept (0..1).
  final int current, longest, fullDays;
  final double rate;
}

/// Streaks and totals for the view. For all habits a day is kept at 70 percent
/// or more done, or when everything was skipped; for one habit, its own
/// streak rules apply. An open today never breaks a streak.
GridStats gridStats({
  required List<Habit> habits,
  required HabitDaysById days,
  required String today,
  String? selected,
}) {
  if (selected != null) {
    final h = habits.where((h) => h.id == selected).firstOrNull;
    if (h == null) {
      return const GridStats(current: 0, longest: 0, fullDays: 0, rate: 0);
    }
    final s = habitStats(h, days[h.id] ?? const {}, today);
    return GridStats(
      current: s.current,
      longest: s.longest,
      fullDays: s.totalDone,
      rate: s.monthRate,
    );
  }
  final hs = _active(habits);
  if (hs.isEmpty) {
    return const GridStats(current: 0, longest: 0, fullDays: 0, rate: 0);
  }
  final earliest = hs
      .map((h) => h.startDate)
      .reduce((a, b) => a.compareTo(b) < 0 ? a : b);
  final from = gridStart(today);
  final begin = earliest.compareTo(from) > 0 ? earliest : from;
  bool? kept(String day) {
    final c = _all(hs, days, day);
    if (c.kind == CellKind.none) return null;
    return c.kind == CellKind.skipped || c.level >= 3;
  }

  var run = 0, longest = 0, full = 0;
  final rateFrom = addDays(today, -29).compareTo(begin) > 0
      ? addDays(today, -29)
      : begin;
  var keptRecent = 0, elapsed = 0;
  for (var d = begin; d.compareTo(today) <= 0; d = addDays(d, 1)) {
    final k = kept(d);
    if (k == null) continue;
    final c = _all(hs, days, d);
    if (c.level == 4 && c.kind == CellKind.level) full++;
    if (k) {
      run++;
      if (run > longest) longest = run;
    } else if (d != today) {
      run = 0;
    }
    if (d.compareTo(rateFrom) >= 0 && (d != today || k)) {
      elapsed++;
      if (k) keptRecent++;
    }
  }
  return GridStats(
    current: run,
    longest: longest,
    fullDays: full,
    rate: elapsed == 0 ? 0 : keptRecent / elapsed,
  );
}

String gridSummary({required String name, required GridStats stats}) {
  String days(int n) => '$n day${n == 1 ? '' : 's'}';
  return 'Habit grid, $name. ${stats.current} day streak, '
      'longest ${days(stats.longest)}, ${days(stats.fullDays)} done in full, '
      '${(stats.rate * 100).round()} percent of the last 30 days.';
}
