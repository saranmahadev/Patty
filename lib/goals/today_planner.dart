import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import 'goal_detail_screen.dart';
import 'goal_tile.dart';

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
