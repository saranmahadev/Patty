import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/habits.dart';

import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late PlannerRepository p;
  setUp(() {
    h = RepoHarness();
    var n = 0;
    p = PlannerRepository(h.db, newId: () => 'p${++n}');
  });
  tearDown(() => h.close());

  test('GOAL-1 a target goal keeps the baseline it was created with', () async {
    final id = await p.createGoal(
      name: 'Reach 80 kg',
      category: 'weight',
      kind: GoalKind.target,
      metric: GoalMetric.weight,
      target: 80,
      baseline: 114,
      startDate: '2026-11-01',
    );
    final g = (await p.goals()).single;
    expect(g.id, id);
    expect(g.baseline, 114);
    expect(g.status, GoalStatus.active);
    expect(g.unit, 'kg');
  });

  test('GOAL-6 pause, resume, complete and history', () async {
    final id = await p.createGoal(
      name: 'Water',
      category: 'water',
      kind: GoalKind.daily,
      metric: GoalMetric.water,
      target: 2500,
      startDate: '2026-11-01',
    );
    await p.setGoalStatus(id, GoalStatus.paused);
    expect((await p.goals()).single.status, GoalStatus.paused);
    await p.setGoalStatus(id, GoalStatus.active);
    expect((await p.goals()).single.status, GoalStatus.active);
    await p.setGoalStatus(id, GoalStatus.completed, today: '2026-11-22');
    final g = (await p.goals()).single;
    expect(g.status, GoalStatus.completed);
    expect(g.completedDate, '2026-11-22');
    await p.setGoalStatus(id, GoalStatus.active);
    expect((await p.goals()).single.completedDate, isNull);
  });

  test('GOAL-7 editing keeps baseline and start date', () async {
    final id = await p.createGoal(
      name: 'A',
      category: 'weight',
      kind: GoalKind.target,
      metric: GoalMetric.weight,
      target: 80,
      baseline: 114,
      startDate: '2026-11-01',
    );
    await p.updateGoal(id, name: 'B', target: 78, targetDate: '2027-01-01');
    final g = (await p.goals()).single;
    expect([g.name, g.target, g.targetDate], ['B', 78, '2027-01-01']);
    expect([g.baseline, g.startDate], [114, '2026-11-01']);
  });

  test('GOAL-9 watchGoals streams changes; delete removes', () async {
    final seen = p.watchGoals();
    final saw = expectLater(
      seen,
      emitsThrough(predicate<List<Goal>>((l) => l.length == 1)),
    );
    final id = await p.createGoal(
      name: 'A',
      category: 'mood',
      kind: GoalKind.consistency,
      metric: GoalMetric.days,
      target: 7,
      startDate: '2026-11-01',
    );
    await saw;
    await p.deleteGoal(id);
    expect(await p.goals(), isEmpty);
  });

  Future<String> walk({int perWeek = 7}) => p.createHabit(
    name: 'Walk',
    icon: 'walk',
    category: 'workout',
    timesPerWeek: perWeek,
    startDate: '2026-11-01',
  );

  test('HAB-1 mark done and undo', () async {
    final id = await walk();
    await p.setHabitDay(id, '2026-11-22', HabitState.done);
    expect(await p.habitDays(id), {'2026-11-22': HabitState.done});
    await p.setHabitDay(id, '2026-11-22', null);
    expect(await p.habitDays(id), isEmpty);
  });

  test('HAB-2 skip replaces done for the same day', () async {
    final id = await walk();
    await p.setHabitDay(id, '2026-11-22', HabitState.done);
    await p.setHabitDay(id, '2026-11-22', HabitState.skipped);
    expect(await p.habitDays(id), {'2026-11-22': HabitState.skipped});
  });

  test('HAB-8 editing keeps the history', () async {
    final id = await walk();
    await p.setHabitDay(id, '2026-11-20', HabitState.done);
    await p.updateHabit(id, name: 'Walk 30', timesPerWeek: 4, icon: 'run');
    final hb = (await p.habits()).single;
    expect([hb.name, hb.timesPerWeek, hb.icon], ['Walk 30', 4, 'run']);
    expect(await p.habitDays(id), hasLength(1));
  });

  test('HAB-9 archive hides from the list but keeps history', () async {
    final id = await walk();
    await p.setHabitDay(id, '2026-11-20', HabitState.done);
    await p.archiveHabit(id);
    expect(await p.habits(), isEmpty);
    expect(await p.habits(includeArchived: true), hasLength(1));
    expect(await p.habitDays(id), hasLength(1));
    await p.archiveHabit(id, archived: false);
    expect(await p.habits(), hasLength(1));
  });

  test('HAB-7 habit days can be read for a window', () async {
    final id = await walk();
    await p.setHabitDay(id, '2026-10-30', HabitState.done);
    await p.setHabitDay(id, '2026-11-02', HabitState.done);
    final m = await p.habitDays(id, from: '2026-11-01', to: '2026-11-30');
    expect(m.keys, ['2026-11-02']);
  });
}
