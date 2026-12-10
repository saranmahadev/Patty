import '../domain/log.dart';
import 'hc_models.dart';

/// Decides when an incoming record looks like something already logged.
/// It only ever suggests; the user decides what happens.
class HcDuplicates {
  static const weightWindow = Duration(minutes: 10);
  static const foodWindow = Duration(minutes: 5);

  static Log? find(HcRecord r, Iterable<Log> mine) {
    for (final l in mine) {
      if (l.deletedAt != null) continue;
      if (_same(r, l)) return l;
    }
    return null;
  }

  static bool _same(HcRecord r, Log l) {
    switch (l) {
      case WeightLog _ when r.type == HcType.weight:
        return l.createdAt.difference(r.start).abs() <= weightWindow;
      case WaterLog _ when r.type == HcType.water:
        return _minute(l.createdAt) == _minute(r.start) && l.ml == r.ml;
      case SleepLog _ when r.type == HcType.sleep:
        final span = (l.wakeMinutes - l.bedMinutes + 1440) % 1440;
        return _overlapsMost(
          l.createdAt.subtract(Duration(minutes: span)),
          l.createdAt,
          r.start,
          r.end,
        );
      case WorkoutLog _ when r.type == HcType.workout:
        return _overlapsMost(
          l.createdAt,
          l.createdAt.add(Duration(minutes: l.durationMin)),
          r.start,
          r.end,
        );
      case FoodLog _ when r.type == HcType.food:
        return l.createdAt.difference(r.start).abs() <= foodWindow &&
            ((l.nutrition.kcal) - (r.nutrition?.kcal ?? -1)).abs() < 1;
      default:
        return false;
    }
  }

  static int _minute(DateTime d) => d.millisecondsSinceEpoch ~/ 60000;

  /// True when the overlap is more than half of the longer of the two spans.
  static bool _overlapsMost(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    final s = aStart.isAfter(bStart) ? aStart : bStart;
    final e = aEnd.isBefore(bEnd) ? aEnd : bEnd;
    final overlap = e.difference(s).inMinutes;
    final longer = [
      aEnd.difference(aStart).inMinutes,
      bEnd.difference(bStart).inMinutes,
    ].reduce((a, b) => a > b ? a : b);
    return longer > 0 && overlap * 2 > longer;
  }
}
