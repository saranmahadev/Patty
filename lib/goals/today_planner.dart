import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import '../domain/habits.dart';
import 'goal_detail_screen.dart';
import 'goal_tile.dart';
import 'habits_section.dart';

/// Today's habits with Done / Pending. Hidden when there are none.
class TodayHabits extends StatelessWidget {
  const TodayHabits({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Habit>>(
    stream: deps.planner.watchHabits(),
    builder: (context, snap) {
      final hs = (snap.data ?? const <Habit>[])
          .where((h) => h.startDate.compareTo(deps.today) <= 0)
          .toList();
      if (hs.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle("Today's habits"),
          for (final h in hs) HabitRow(deps: deps, habit: h),
        ],
      );
    },
  );
}

/// The first active goal and its progress. Hidden when there is none.
class TodayGoal extends StatelessWidget {
  const TodayGoal({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Goal>>(
    stream: deps.planner.watchGoals(),
    builder: (context, snap) {
      final g = (snap.data ?? const <Goal>[])
          .where((g) => g.status == GoalStatus.active)
          .firstOrNull;
      if (g == null) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Active goal'),
          GoalTile(
            deps: deps,
            goal: g,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => GoalDetailScreen(deps: deps, goalId: g.id),
              ),
            ),
          ),
        ],
      );
    },
  );
}
