import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habit_grid.dart';
import '../domain/habits.dart';
import '../domain/habit_week.dart';
import 'habit_grid_view.dart';
import 'habit_month_view.dart';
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
            final week = weekSummary(habits: habits, days: days, today: today);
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
            final dueNone = week.dueToday == 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TodaySummary(week: week, dueNone: dueNone),
                const SizedBox(height: Space.s),
                Padding(
                  padding: const EdgeInsets.only(left: 48 + Space.s),
                  child: Row(
                    children: [
                      for (var i = 0; i < 7; i++) ...[
                        SizedBox(
                          width: 16,
                          child: Text(
                            const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                            textAlign: TextAlign.center,
                            style: t.bodySmall?.copyWith(
                              fontSize: 10,
                              color: i == 6 ? x.primary : x.ink3,
                            ),
                          ),
                        ),
                        if (i < 6) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                for (final w in week.habits.where(
                  (w) => w.habit.startDate.compareTo(today) <= 0,
                ))
                  WeekHabitRow(deps: deps, week: w),
                const SectionTitle('Year'),
                Row(
                  children: [
                    stat('stat-current', '${stats.current}', 'Streak'),
                    stat('stat-longest', '${stats.longest}', 'Best streak'),
                    stat('stat-full', '${stats.fullDays}', 'Days in full'),
                    stat(
                      'stat-rate',
                      '${(stats.rate * 100).round()}%',
                      'Last 30 days',
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      KeyedSubtree(
                        key: const Key('pick-all'),
                        child: QuickChip(
                          'All',
                          selected: selected == null,
                          onTap: () => setState(() => _selected = null),
                        ),
                      ),
                      for (final h in habits) ...[
                        const SizedBox(width: Space.s),
                        KeyedSubtree(
                          key: Key('pick-${h.id}'),
                          child: QuickChip(
                            h.name,
                            selected: selected == h.id,
                            onTap: () => setState(() => _selected = h.id),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                HabitMonthView(
                  key: ValueKey('month-$selected'),
                  grid: grid,
                  today: today,
                ),
                const SizedBox(height: Space.l),
                const Eyebrow('Last 52 weeks'),
                const SizedBox(height: Space.s),
                HabitGridView(
                  grid: grid,
                  summary: gridSummary(name: name, stats: stats),
                ),
                const SizedBox(height: Space.s),
                Text(
                  'A filled circle is a day with everything done. Dashed: '
                  'skipped. Empty: not done.',
                  style: t.bodySmall,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.week, required this.dueNone});
  final WeekSummary week;
  final bool dueNone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final x = context.tokens;
    final frac = week.dueToday == 0 ? 0.0 : week.doneToday / week.dueToday;
    final headline = dueNone
        ? 'Nothing due today'
        : '${week.doneToday} of ${week.dueToday} done today';
    final line = week.planned == 0
        ? 'Nothing planned this week yet.'
        : 'This week: ${week.percent}% of your plan'
              '${week.toGo > 0 ? ', ${week.toGo} to go' : ', all done'}.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Row(
        children: [
          Semantics(
            label: headline,
            excludeSemantics: true,
            child: SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: frac,
                      strokeWidth: 7,
                      strokeCap: StrokeCap.round,
                      backgroundColor: x.hairline,
                      color: x.primary,
                    ),
                  ),
                  Text(
                    '${week.doneToday}/${week.dueToday}',
                    style: t.titleMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  key: const Key('week-today'),
                  style: t.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(line, style: t.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
