import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/domain/habits.dart';
import 'package:patty/goals/habit_auto.dart';

import '../support/repo_harness.dart';

void main() {
  late RepoHarness h;
  late PlannerRepository planner;
  late HabitAutoComplete auto;
  var n = 0;

  Future<String> habit(
    String name,
    String cat, {
    String start = '2026-11-01',
  }) => planner.createHabit(
    name: name,
    icon: 'x',
    category: cat,
    startDate: start,
  );

  setUp(() {
    h = RepoHarness();
    planner = PlannerRepository(h.db, newId: () => 'h${++n}');
    auto = HabitAutoComplete(h.db, h.repo, planner, today: () => '2026-11-22');
  });
  tearDown(() async {
    auto.dispose();
    await h.close();
  });

  final at = DateTime.utc(2026, 11, 22, 6);

  test('AUTO-1 AUTO-2 a log completes only the habit of its tracker', () async {
    final w = await habit('Weigh-in', 'weight');
    final water = await habit('Water', 'water');
    final late = await habit('Later', 'weight', start: '2026-12-01');
    await h.repo.createWeight(80, at: at);
    expect(await auto.syncDay('2026-11-22'), 1);
    final days = await planner.habitDays(
      w,
      from: '2026-11-22',
      to: '2026-11-22',
    );
    expect(days['2026-11-22'], HabitState.done);
    expect(await planner.habitDays(water), isEmpty);
    expect(await planner.habitDays(late), isEmpty);
  });

  test('AUTO-2 every category maps to its tracker', () async {
    final ids = {
      for (final c in [
        'weight',
        'body',
        'nutrition',
        'water',
        'sleep',
        'workout',
        'mood',
      ])
        c: await habit(c, c),
    };
    await h.repo.createWeight(80, at: at);
    await h.repo.createMeasurement('waist', 80, at: at);
    await h.repo.createWater(250, at: at);
    await h.repo.createMood(4, at: at);
    expect(await auto.syncDay('2026-11-22'), 4);
    for (final c in ['weight', 'body', 'water', 'mood']) {
      expect(await planner.habitDays(ids[c]!), isNotEmpty, reason: c);
    }
    for (final c in ['nutrition', 'sleep', 'workout']) {
      expect(await planner.habitDays(ids[c]!), isEmpty, reason: c);
    }
  });

  test(
    'AUTO-3 a marked day is kept and an undo sticks for the session',
    () async {
      final skipped = await habit('Skipped', 'water');
      final undone = await habit('Undone', 'mood');
      await planner.setHabitDay(skipped, '2026-11-22', HabitState.skipped);
      await h.repo.createWater(250, at: at);
      await h.repo.createMood(3, at: at);
      expect(await auto.syncDay('2026-11-22'), 1);
      expect(
        (await planner.habitDays(skipped))['2026-11-22'],
        HabitState.skipped,
      );
      await planner.setHabitDay(undone, '2026-11-22', null);
      await h.repo.createWater(250, at: at);
      expect(await auto.syncDay('2026-11-22'), 0);
      expect(await planner.habitDays(undone), isEmpty);
    },
  );

  test('AUTO-4 deleting the log later does not undo the habit', () async {
    final id = await habit('Water', 'water');
    final log = await h.repo.createWater(250, at: at);
    await auto.syncDay('2026-11-22');
    await h.repo.softDelete(log);
    await auto.syncDay('2026-11-22');
    expect((await planner.habitDays(id))['2026-11-22'], HabitState.done);
  });

  test(
    'AUTO-5 a log made while running completes the habit by itself',
    () async {
      final id = await habit('Water', 'water');
      auto = HabitAutoComplete(
        h.db,
        h.repo,
        planner,
        today: () => '2026-11-22',
        debounce: const Duration(milliseconds: 5),
      )..start();
      await h.repo.createWater(250, at: at);
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        if ((await planner.habitDays(id)).isNotEmpty) break;
      }
      expect((await planner.habitDays(id))['2026-11-22'], HabitState.done);
    },
  );
}
