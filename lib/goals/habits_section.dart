import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import 'habit_detail_screen.dart';
import 'habit_icons.dart';

/// A habit as a row with a one-tap done toggle and its streak.
class HabitRow extends StatelessWidget {
  const HabitRow({super.key, required this.deps, required this.habit});
  final AppDeps deps;
  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final today = deps.today;
    final x = context.tokens;
    return StreamBuilder<Map<String, HabitState>>(
      stream: deps.planner.watchHabitDays(habit.id),
      builder: (context, snap) {
        final days = snap.data ?? const <String, HabitState>{};
        final s = habitStats(habit, days, today);
        final state = days[today];
        final isDone = state == HabitState.done;
        return PattyRow(
          title: habit.name,
          subtitle:
              '${habit.frequencyLabel}'
              '${s.current > 0 ? ' · ${s.current} ${s.unit == 'days' ? 'day' : 'week'}${s.current == 1 ? '' : 's'} streak' : ''}',
          leading: Icon(habitIcon(habit.icon), color: x.ink2),
          trailing: Semantics(
            button: true,
            label:
                '${habit.name} ${isDone ? 'done, tap to undo' : 'mark done'}',
            child: InkWell(
              onTap: () => deps.planner.setHabitDay(
                habit.id,
                today,
                isDone ? null : HabitState.done,
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.s),
                child: Text(
                  switch (state) {
                    HabitState.done => 'Done',
                    HabitState.skipped => 'Skipped',
                    null => 'Pending',
                  },
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: isDone ? x.primary : x.ink3),
                ),
              ),
            ),
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => HabitDetailScreen(deps: deps, habit: habit),
            ),
          ),
        );
      },
    );
  }
}
