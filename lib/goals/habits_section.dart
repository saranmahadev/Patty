import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import 'habit_detail_screen.dart';
import 'check_ring.dart';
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
          trailing: _RingButton(
            key: Key('ring-${habit.id}'),
            name: habit.name,
            state: state,
            onTap: () => deps.planner.setHabitDay(
              habit.id,
              today,
              isDone ? null : HabitState.done,
            ),
            onLongPress: () => deps.planner.setHabitDay(
              habit.id,
              today,
              state == HabitState.skipped ? null : HabitState.skipped,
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

/// The tappable ring: tap marks done or undoes it, long press skips or
/// unskips. Screen readers get both actions and the state in words.
class _RingButton extends StatelessWidget {
  const _RingButton({
    super.key,
    required this.name,
    required this.state,
    required this.onTap,
    required this.onLongPress,
  });
  final String name;
  final HabitState? state;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final word = switch (state) {
      HabitState.done => 'done',
      HabitState.skipped => 'skipped',
      null => 'due',
    };
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: '$name: $word',
      hint: 'Tap to mark done or undo. Long press to skip.',
      onTap: onTap,
      onLongPress: onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: CheckRing(
              state: switch (state) {
                HabitState.done => RingState.done,
                HabitState.skipped => RingState.skipped,
                null => RingState.due,
              },
            ),
          ),
        ),
      ),
    );
  }
}
