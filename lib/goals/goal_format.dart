import 'package:intl/intl.dart';

import '../domain/goals.dart';
import '../domain/units.dart';

/// A goal value in the user's units, such as `95 kg` or `1.8 L`.
String goalValue(GoalMetric m, double v, {required bool imperial}) {
  switch (m) {
    case GoalMetric.weight:
      return '${Units.num1(Units.kgToDisplay(v, imperial: imperial))} '
          '${Units.weightUnit(imperial)}';
    case GoalMetric.waist:
      return '${Units.num1(Units.cmToDisplay(v, imperial: imperial))} '
          '${Units.lengthUnit(imperial)}';
    case GoalMetric.water:
      return Units.waterText(v, imperial: imperial);
    case GoalMetric.sleep:
      return Units.duration((v * 60).round());
    case GoalMetric.calories:
      return '${NumberFormat.decimalPattern().format(v.round())} kcal';
    case GoalMetric.protein:
      return '${v.round()} g';
    case GoalMetric.workouts:
      return '${v.round()} ${v.round() == 1 ? 'session' : 'sessions'}';
    case GoalMetric.workoutMinutes:
      return '${v.round()} min';
    case GoalMetric.days:
      return '${v.round()} ${v.round() == 1 ? 'day' : 'days'}';
  }
}

String kindLabel(GoalKind k) => switch (k) {
  GoalKind.target => 'Target',
  GoalKind.daily => 'Daily',
  GoalKind.weekly => 'Weekly',
  GoalKind.consistency => 'Consistency',
};

String metricLabel(GoalMetric m) => switch (m) {
  GoalMetric.weight => 'Body weight',
  GoalMetric.waist => 'Waist',
  GoalMetric.calories => 'Calories',
  GoalMetric.protein => 'Protein',
  GoalMetric.water => 'Water',
  GoalMetric.sleep => 'Sleep',
  GoalMetric.workouts => 'Workouts',
  GoalMetric.workoutMinutes => 'Workout minutes',
  GoalMetric.days => 'Days logged',
};

/// The caption under a goal: what the number means for its kind.
String progressLine(Goal g, GoalProgress p, {required bool imperial}) {
  final cur = goalValue(g.metric, p.current, imperial: imperial);
  final tgt = goalValue(g.metric, g.target, imperial: imperial);
  return switch (g.kind) {
    GoalKind.target => '$cur / $tgt target',
    GoalKind.daily => '$cur of $tgt today',
    GoalKind.weekly => '$cur of $tgt this week',
    GoalKind.consistency => '$cur of ${g.target.round()} this week',
  };
}

const trackerCategories = [
  ('weight', 'Weight'),
  ('body', 'Body'),
  ('nutrition', 'Nutrition'),
  ('water', 'Water'),
  ('sleep', 'Sleep'),
  ('workout', 'Workout'),
  ('mood', 'Mood'),
];

String categoryOf(GoalMetric m, String? picked) => switch (m) {
  GoalMetric.weight => 'weight',
  GoalMetric.waist => 'body',
  GoalMetric.calories || GoalMetric.protein => 'nutrition',
  GoalMetric.water => 'water',
  GoalMetric.sleep => 'sleep',
  GoalMetric.workouts || GoalMetric.workoutMinutes => 'workout',
  GoalMetric.days => picked ?? 'mood',
};
