import 'package:flutter_test/flutter_test.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/domain/habits.dart';

import '../support/repo_harness.dart';

void main() {
  test(
    'GRID-8 HW-7 the grid reads one window of habit days, never the table',
    () async {
      final h = RepoHarness();
      final p = PlannerRepository(h.db, newId: () => 'h1');
      final id = await p.createHabit(
        name: 'Walk',
        icon: 'walk',
        category: 'workout',
        startDate: '2025-01-01',
      );
      await p.setHabitDay(id, '2025-01-05', HabitState.done);
      await p.setHabitDay(id, '2026-11-20', HabitState.done);
      await p.setHabitDay(id, '2026-11-21', HabitState.skipped);
      final all = await p.watchAllHabitDays(from: '2026-01-01').first;
      expect(all[id], {
        '2026-11-20': HabitState.done,
        '2026-11-21': HabitState.skipped,
      });
      await h.close();
    },
  );
}
