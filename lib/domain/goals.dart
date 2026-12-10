import 'calc.dart';
import 'log.dart';
import 'log_type.dart';
import 'range.dart';

enum GoalKind { target, daily, weekly, consistency }

enum GoalStatus { active, paused, completed }

/// What a goal measures. Values are stored in metric units.
enum GoalMetric {
  weight('kg'),
  waist('cm'),
  calories('kcal'),
  protein('g'),
  water('ml'),
  sleep('h'),
  workouts('sessions'),
  workoutMinutes('min'),
  days('days');

  const GoalMetric(this.unit);
  final String unit;
}

/// Metrics a goal of [kind] may use.
List<GoalMetric> metricsFor(GoalKind kind) => switch (kind) {
  GoalKind.target => [GoalMetric.weight, GoalMetric.waist],
  GoalKind.daily => [
    GoalMetric.calories,
    GoalMetric.protein,
    GoalMetric.water,
    GoalMetric.sleep,
  ],
  GoalKind.weekly => [
    GoalMetric.workouts,
    GoalMetric.workoutMinutes,
    GoalMetric.water,
  ],
  GoalKind.consistency => [GoalMetric.days],
};

/// The tracker a goal category reads from.
LogType logTypeFor(String category) => switch (category) {
  'weight' => LogType.weight,
  'body' => LogType.measurement,
  'nutrition' => LogType.food,
  'water' => LogType.water,
  'sleep' => LogType.sleep,
  'workout' => LogType.workout,
  _ => LogType.mood,
};

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.category,
    required this.kind,
    required this.metric,
    required this.target,
    required this.unit,
    required this.startDate,
    this.baseline,
    this.targetDate,
    this.status = GoalStatus.active,
    this.completedDate,
  });

  final String id, name, category, unit, startDate;
  final GoalKind kind;
  final GoalMetric metric;
  final double target;
  final double? baseline;
  final String? targetDate, completedDate;
  final GoalStatus status;

  Goal copyWith({
    String? name,
    double? target,
    String? targetDate,
    GoalStatus? status,
    String? completedDate,
  }) => Goal(
    id: id,
    name: name ?? this.name,
    category: category,
    kind: kind,
    metric: metric,
    target: target ?? this.target,
    unit: unit,
    startDate: startDate,
    baseline: baseline,
    targetDate: targetDate ?? this.targetDate,
    status: status ?? this.status,
    completedDate: completedDate ?? this.completedDate,
  );
}

class GoalProgress {
  const GoalProgress({
    required this.current,
    required this.fraction,
    this.daysMet,
  });

  /// The measured value now (kg, ml, sessions...).
  final double current;

  /// 0..1.
  final double fraction;

  /// Daily goals: days of the last 7 that reached the target.
  final int? daysMet;

  bool get reached => fraction >= 1;
  int get percent => (fraction * 100).floor();
}

/// The only days a goal needs to read: its own window, never all logs.
DayRange goalWindow(Goal g, String today) => switch (g.kind) {
  GoalKind.target => DayRange(
    g.startDate.compareTo(today) > 0 ? today : g.startDate,
    today,
  ),
  GoalKind.daily => DayRange(addDays(today, -6), today),
  _ => DayRange(weekStart(today), today),
};

Set<LogType> goalTypes(Goal g) => switch (g.metric) {
  GoalMetric.weight => {LogType.weight},
  GoalMetric.waist => {LogType.measurement},
  GoalMetric.calories || GoalMetric.protein => {LogType.food},
  GoalMetric.water => {LogType.water},
  GoalMetric.sleep => {LogType.sleep},
  GoalMetric.workouts || GoalMetric.workoutMinutes => {LogType.workout},
  GoalMetric.days => {logTypeFor(g.category)},
};

double _value(GoalMetric m, Iterable<Log> logs) {
  switch (m) {
    case GoalMetric.calories:
      return logs.whereType<FoodLog>().fold(
        0.0,
        (a, l) => a + l.nutrition.kcal,
      );
    case GoalMetric.protein:
      return logs.whereType<FoodLog>().fold(
        0.0,
        (a, l) => a + l.nutrition.protein,
      );
    case GoalMetric.water:
      return logs.whereType<WaterLog>().fold(0.0, (a, l) => a + l.ml);
    case GoalMetric.sleep:
      return logs.whereType<SleepLog>().fold(
        0.0,
        (a, l) => a + Calc.sleepMinutes(l.bedMinutes, l.wakeMinutes) / 60,
      );
    case GoalMetric.workouts:
      return logs.whereType<WorkoutLog>().length.toDouble();
    case GoalMetric.workoutMinutes:
      return logs.whereType<WorkoutLog>().fold(
        0.0,
        (a, l) => a + l.durationMin,
      );
    default:
      return 0;
  }
}

/// Progress from the logs in [goalWindow]. Deterministic and pure.
GoalProgress evaluateGoal(Goal g, Iterable<Log> logs, String today) {
  final live = logs.where((l) => l.deletedAt == null).toList();
  switch (g.kind) {
    case GoalKind.target:
      double? latest;
      DateTime? at;
      final type = g.metric == GoalMetric.weight ? LogType.weight : null;
      for (final l in live) {
        double? v;
        if (type != null && l is WeightLog) v = l.kg;
        if (type == null && l is MeasurementLog && l.site == 'waist') v = l.cm;
        if (v != null && (at == null || l.createdAt.isAfter(at))) {
          latest = v;
          at = l.createdAt;
        }
      }
      final cur = latest ?? g.baseline ?? 0;
      return GoalProgress(
        current: cur,
        fraction: Calc.targetProgress(
          start: g.baseline ?? cur,
          current: cur,
          target: g.target,
        ),
      );
    case GoalKind.daily:
      final byDay = <String, List<Log>>{};
      for (final l in live) {
        (byDay[l.localDay] ??= []).add(l);
      }
      final todayV = _value(g.metric, byDay[today] ?? const []);
      var met = 0;
      for (var i = 0; i < 7; i++) {
        final d = addDays(today, -i);
        if (g.startDate.compareTo(d) <= 0 &&
            _value(g.metric, byDay[d] ?? const []) >= g.target) {
          met++;
        }
      }
      return GoalProgress(
        current: todayV,
        fraction: Calc.quantityProgress(todayV, g.target),
        daysMet: met,
      );
    case GoalKind.weekly:
      final v = _value(g.metric, live);
      return GoalProgress(
        current: v,
        fraction: Calc.quantityProgress(v, g.target),
      );
    case GoalKind.consistency:
      final n = live.map((l) => l.localDay).toSet().length.toDouble();
      return GoalProgress(
        current: n,
        fraction: Calc.quantityProgress(n, g.target),
      );
  }
}
