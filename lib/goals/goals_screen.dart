import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import '../domain/habits.dart';
import 'goal_detail_screen.dart';
import 'goal_tile.dart';
import 'habits_section.dart';
import 'new_goal_screen.dart';
import 'new_habit_screen.dart';

/// The Goals tab: measurable goals, and the habits that help reach them.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _habits = false;

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return PattyPage(
      eyebrow: 'Goals',
      title: _habits ? 'Habits' : 'Goals',
      actions: [
        IconButton(
          tooltip: _habits ? 'New habit' : 'New goal',
          icon: const Icon(Icons.add),
          onPressed: () => _open(
            _habits ? NewHabitScreen(deps: deps) : NewGoalScreen(deps: deps),
          ),
        ),
      ],
      children: [
        Row(
          children: [
            QuickChip(
              'Goals',
              selected: !_habits,
              onTap: () => setState(() => _habits = false),
            ),
            const SizedBox(width: Space.s),
            QuickChip(
              'Habits',
              selected: _habits,
              onTap: () => setState(() => _habits = true),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        if (_habits)
          _HabitList(deps: deps)
        else
          _GoalList(deps: deps, open: _open),
      ],
    );
  }
}

class _GoalList extends StatelessWidget {
  const _GoalList({required this.deps, required this.open});
  final AppDeps deps;
  final void Function(Widget) open;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Goal>>(
    stream: deps.planner.watchGoals(),
    builder: (context, snap) {
      final all = snap.data ?? const <Goal>[];
      Iterable<Goal> of(GoalStatus s) => all.where((g) => g.status == s);
      Widget tiles(Iterable<Goal> gs) => Column(
        children: [
          for (final g in gs) ...[
            GoalTile(
              deps: deps,
              goal: g,
              onTap: () => open(GoalDetailScreen(deps: deps, goalId: g.id)),
            ),
            const Hairline(),
          ],
        ],
      );
      if (all.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.l),
          child: Text(
            'No goals yet. A goal is a measurable outcome, such as reaching '
            'a weight or drinking 2.5 L daily. Progress updates from your '
            'logs.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (of(GoalStatus.active).isNotEmpty) ...[
            const Eyebrow('Active'),
            tiles(of(GoalStatus.active)),
          ],
          if (of(GoalStatus.paused).isNotEmpty) ...[
            const SectionTitle('Paused'),
            tiles(of(GoalStatus.paused)),
          ],
          if (of(GoalStatus.completed).isNotEmpty) ...[
            const SectionTitle('History'),
            tiles(of(GoalStatus.completed)),
          ],
        ],
      );
    },
  );
}

class _HabitList extends StatelessWidget {
  const _HabitList({required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Habit>>(
    stream: deps.planner.watchHabits(),
    builder: (context, snap) {
      final hs = snap.data ?? const <Habit>[];
      if (hs.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.l),
          child: Text(
            'No habits yet. A habit is a repeated action, such as a morning '
            'weigh-in. Missing a day never erases your history.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        );
      }
      return Column(
        children: [for (final h in hs) HabitRow(deps: deps, habit: h)],
      );
    },
  );
}
