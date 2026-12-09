import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';

int _n = 0;
DateTime _at(String day, [int h = 8]) {
  final d = parseDay(day);
  return DateTime.utc(d.year, d.month, d.day, h);
}

WeightLog w(String day, double kg, [int h = 8]) => WeightLog(
  id: 'w${++_n}',
  createdAt: _at(day, h),
  tzOffsetMinutes: 0,
  kg: kg,
);
WaterLog water(String day, int ml) =>
    WaterLog(id: 'a${++_n}', createdAt: _at(day), tzOffsetMinutes: 0, ml: ml);
FoodLog food(String day, double protein, double kcal) => FoodLog(
  id: 'f${++_n}',
  createdAt: _at(day),
  tzOffsetMinutes: 0,
  meal: MealType.lunch,
  name: 'x',
  grams: 100,
  nutrition: Nutrition(kcal: kcal, protein: protein),
);
WorkoutLog run(String day, int min) => WorkoutLog(
  id: 'r${++_n}',
  createdAt: _at(day),
  tzOffsetMinutes: 0,
  kind: WorkoutKind.running,
  durationMin: min,
);
MoodLog mood(String day) =>
    MoodLog(id: 'm${++_n}', createdAt: _at(day), tzOffsetMinutes: 0, level: 4);

Goal goal(
  GoalKind kind,
  GoalMetric metric,
  double target, {
  double? baseline,
  String start = '2026-11-01',
  String category = 'weight',
}) => Goal(
  id: 'g',
  name: 'g',
  category: category,
  kind: kind,
  metric: metric,
  target: target,
  unit: metric.unit,
  startDate: start,
  baseline: baseline,
);

void main() {
  const today = '2026-11-22'; // a Sunday

  test('GOAL-1 target progress runs from baseline, down', () {
    final g = goal(GoalKind.target, GoalMetric.weight, 80, baseline: 114);
    final p = evaluateGoal(g, [w('2026-11-20', 95)], today);
    expect(p.current, 95);
    expect(p.percent, 55);
  });

  test('GOAL-1 target progress up, and no log falls back to baseline', () {
    final g = goal(GoalKind.target, GoalMetric.weight, 70, baseline: 60);
    expect(evaluateGoal(g, [w('2026-11-20', 65)], today).fraction, 0.5);
    final none = evaluateGoal(g, const [], today);
    expect(none.current, 60);
    expect(none.fraction, 0);
  });

  test('GOAL-1 uses the latest weight, not the lowest', () {
    final g = goal(GoalKind.target, GoalMetric.weight, 80, baseline: 100);
    final p = evaluateGoal(
      g,
      [w('2026-11-10', 90), w('2026-11-20', 95)],
      today,
    );
    expect(p.current, 95);
  });

  test('GOAL-2 daily goal: today against target and days met in 7', () {
    final g = goal(GoalKind.daily, GoalMetric.water, 2500, category: 'water');
    final p = evaluateGoal(
      g,
      [
        water(today, 1800),
        water('2026-11-21', 2500),
        water('2026-11-20', 3000),
        water('2026-11-10', 9000),
      ],
      today,
    );
    expect(p.current, 1800);
    expect(p.percent, 72);
    expect(p.daysMet, 2);
  });

  test('GOAL-2 daily protein sums the day', () {
    final g = goal(
      GoalKind.daily,
      GoalMetric.protein,
      100,
      category: 'nutrition',
    );
    final p = evaluateGoal(g, [food(today, 40, 300), food(today, 35, 200)], today);
    expect(p.current, 75);
  });

  test('GOAL-2 days before the start date are not counted as met', () {
    final g = goal(
      GoalKind.daily,
      GoalMetric.water,
      2000,
      category: 'water',
      start: '2026-11-21',
    );
    final p = evaluateGoal(
      g,
      [water(today, 2000), water('2026-11-20', 2000)],
      today,
    );
    expect(p.daysMet, 1);
  });

  test('GOAL-3 weekly goal counts the Monday-start week', () {
    final g = goal(
      GoalKind.weekly,
      GoalMetric.workouts,
      4,
      category: 'workout',
    );
    final p = evaluateGoal(g, [run('2026-11-16', 30), run(today, 30)], today);
    expect(p.current, 2);
    expect(p.percent, 50);
    expect(goalWindow(g, today).from, '2026-11-16');
  });

  test('GOAL-4 consistency counts distinct days with a log', () {
    final g = goal(
      GoalKind.consistency,
      GoalMetric.days,
      7,
      category: 'mood',
    );
    final p = evaluateGoal(
      g,
      [mood(today), mood(today), mood('2026-11-21')],
      today,
    );
    expect(p.current, 2);
  });

  test('GOAL-5 deleted logs do not count', () {
    final g = goal(GoalKind.daily, GoalMetric.water, 1000, category: 'water');
    final gone = WaterLog(
      id: 'x',
      createdAt: _at(today),
      tzOffsetMinutes: 0,
      deletedAt: _at(today),
      ml: 500,
    );
    expect(evaluateGoal(g, [gone], today).current, 0);
  });

  test('GOAL-8 reaching the target reports reached, never closes', () {
    final g = goal(GoalKind.daily, GoalMetric.water, 1000, category: 'water');
    final p = evaluateGoal(g, [water(today, 1200)], today);
    expect(p.reached, isTrue);
    expect(p.fraction, 1);
  });

  test('GOAL-10 metrics valid per kind', () {
    expect(metricsFor(GoalKind.target), [GoalMetric.weight, GoalMetric.waist]);
    expect(metricsFor(GoalKind.consistency), [GoalMetric.days]);
    expect(metricsFor(GoalKind.daily), contains(GoalMetric.sleep));
    expect(metricsFor(GoalKind.weekly), isNot(contains(GoalMetric.sleep)));
  });

  test('GOAL-11 windows are bounded, target reads from its start', () {
    final t = goal(GoalKind.target, GoalMetric.weight, 80, start: '2026-10-01');
    expect(goalWindow(t, today).from, '2026-10-01');
    final d = goal(GoalKind.daily, GoalMetric.water, 1, category: 'water');
    expect(goalWindow(d, today).from, '2026-11-16');
  });
}
