import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habit_grid.dart';
import '../domain/habits.dart';
import 'habit_grid_view.dart';
import 'habits_section.dart';

/// The body of the Habits tab. All figures come from the stored days.
class HabitsView extends StatefulWidget {
  const HabitsView({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<HabitsView> createState() => _HabitsViewState();
}

class _HabitsViewState extends State<HabitsView> {
  String? _selected;
  List<Habit>? _habits;
  HabitDaysById _days = const {};
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    final p = widget.deps.planner;
    _subs.add(p.watchHabits().listen((h) => setState(() => _habits = h)));
    _subs.add(
      p
          .watchAllHabitDays(from: gridStart(widget.deps.today))
          .listen((d) => setState(() => _days = d)),
    );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final today = deps.today;
    final days = _days;
    return Builder(
      builder: (context) {
        final habits = _habits ?? const <Habit>[];
        if (habits.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.l),
            child: Text(
              'No habits yet. A habit is a repeated action, such as a morning '
              'weigh-in. Missing a day never erases your history.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        final selected = habits.any((h) => h.id == _selected)
            ? _selected
            : null;
        return Builder(
          builder: (context) {
            final stats = gridStats(
              habits: habits,
              days: days,
              today: today,
              selected: selected,
            );
            final name = selected == null
                ? 'Every habit'
                : habits.firstWhere((h) => h.id == selected).name;
            final grid = buildGrid(
              habits: habits,
              days: days,
              today: today,
              selected: selected,
            );
            final t = Theme.of(context).textTheme;
            final x = context.tokens;
            Widget stat(String key, String value, String label) => Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, key: Key(key), style: t.headlineMedium),
                  Text(label, style: t.bodySmall),
                ],
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${stats.current}',
                      key: const Key('stat-current'),
                      style: t.displayMedium,
                    ),
                    const SizedBox(width: Space.s),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'day streak · $name',
                        style: t.bodyMedium?.copyWith(color: x.ink2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Row(
                  children: [
                    stat('stat-longest', '${stats.longest}', 'Longest'),
                    stat('stat-full', '${stats.fullDays}', 'Full days'),
                    stat(
                      'stat-rate',
                      '${(stats.rate * 100).round()}%',
                      'Last 30 days',
                    ),
                  ],
                ),
                const SizedBox(height: Space.l),
                HabitGridView(
                  grid: grid,
                  summary: gridSummary(name: name, stats: stats),
                ),
                const SizedBox(height: Space.s),
                Text(
                  'A circle is a full day. Outlined: skipped. Empty: not done.',
                  style: t.bodySmall,
                ),
                const SizedBox(height: Space.m),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    KeyedSubtree(
                      key: const Key('pick-all'),
                      child: QuickChip(
                        'All',
                        selected: selected == null,
                        onTap: () => setState(() => _selected = null),
                      ),
                    ),
                    for (final h in habits)
                      KeyedSubtree(
                        key: Key('pick-${h.id}'),
                        child: QuickChip(
                          h.name,
                          selected: selected == h.id,
                          onTap: () => setState(() => _selected = h.id),
                        ),
                      ),
                  ],
                ),
                const SectionTitle("Today's habits"),
                for (final h in habits.where(
                  (h) => h.startDate.compareTo(today) <= 0,
                ))
                  HabitRow(deps: deps, habit: h),
              ],
            );
          },
        );
      },
    );
  }
}
