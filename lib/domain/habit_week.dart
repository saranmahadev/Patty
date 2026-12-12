import 'habit_grid.dart';
import 'habits.dart';
import 'range.dart';

/// A day's mark in a habit's week strip.
/// [today] is today while it is still open (neither done nor skipped).
enum DotKind { done, skipped, missed, future, today }

class HabitWeek {
  const HabitWeek({
    required this.habit,
    required this.dots,
    required this.done,
    required this.planned,
    required this.streak,
  });
  final Habit habit;

  /// Monday to Sunday of the current week.
  final List<DotKind> dots;

  /// Days done this week, capped at [planned].
  final int done, planned;

  /// The current streak, in days for daily habits and weeks for weekly ones.
  final int streak;

  bool get dueToday => dots[6] != DotKind.future;
}

class WeekSummary {
  const WeekSummary(this.habits, this.doneToday, this.dueToday);
  final List<HabitWeek> habits;
  final int doneToday, dueToday;

  int get planned => habits.fold(0, (a, h) => a + h.planned);
  int get done => habits.fold(0, (a, h) => a + h.done);
  int get toGo => planned - done;
  int get percent => planned == 0 ? 0 : (100 * done / planned).round();
}

/// This week for every habit still in use that has begun: its seven dots, its
/// plan and its count, plus how many are done today. A skipped day leaves the
/// plan of a daily habit; a weekly habit plans its times a week.
WeekSummary weekSummary({
  required List<Habit> habits,
  required HabitDaysById days,
  required String today,
}) {
  final monday = weekStart(today);
  final sunday = addDays(monday, 6);
  final out = <HabitWeek>[];
  var doneToday = 0, dueToday = 0;
  for (final h in habits) {
    if (h.archived || h.startDate.compareTo(sunday) > 0) continue;
    final mine = days[h.id] ?? const <String, HabitState>{};
    final dots = <DotKind>[];
    var done = 0, skipped = 0, inScope = 0;
    for (var i = 0; i < 7; i++) {
      final d = addDays(monday, i);
      final s = mine[d];
      final started = d.compareTo(h.startDate) >= 0;
      if (started) inScope++;
      if (s == HabitState.done) {
        done++;
        dots.add(DotKind.done);
      } else if (s == HabitState.skipped) {
        if (started) skipped++;
        dots.add(DotKind.skipped);
      } else if (d == today && started) {
        dots.add(DotKind.today);
      } else if (d.compareTo(today) < 0 && started) {
        dots.add(DotKind.missed);
      } else {
        dots.add(DotKind.future);
      }
    }
    final planned = h.daily
        ? (inScope - skipped).clamp(0, 7)
        : h.timesPerWeek.clamp(0, 7);
    final stats = habitStats(h, mine, today);
    out.add(
      HabitWeek(
        habit: h,
        dots: dots,
        done: done > planned ? planned : done,
        planned: planned,
        streak: stats.current,
      ),
    );
    if (h.startDate.compareTo(today) <= 0) {
      final t = mine[today];
      if (t != HabitState.skipped) dueToday++;
      if (t == HabitState.done) doneToday++;
    }
  }
  return WeekSummary(out, doneToday, dueToday);
}
