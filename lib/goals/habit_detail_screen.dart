import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import '../domain/log.dart';
import 'new_habit_screen.dart';

/// Calendar, streaks and rates for one habit.
class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.deps, required this.habit});
  final AppDeps deps;
  final Habit habit;
  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late String _month = '${widget.deps.today.substring(0, 7)}-01';

  String _monthEnd(String first) {
    final d = parseDay(first);
    return dayKey(DateTime.utc(d.year, d.month + 1, 0));
  }

  Future<void> _cycle(String day, HabitState? cur) async {
    final next = switch (cur) {
      null => HabitState.done,
      HabitState.done => HabitState.skipped,
      HabitState.skipped => null,
    };
    await widget.deps.planner.setHabitDay(widget.habit.id, day, next);
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final t = Theme.of(context).textTheme;
    final x = context.tokens;
    final today = deps.today;
    return StreamBuilder<List<Habit>>(
      stream: deps.planner.watchHabits(includeArchived: true),
      builder: (context, hs) {
        final h =
            (hs.data ?? const <Habit>[])
                .where((e) => e.id == widget.habit.id)
                .firstOrNull ??
            widget.habit;
        return StreamBuilder<Map<String, HabitState>>(
          stream: deps.planner.watchHabitDays(h.id),
          builder: (context, ds) {
            final days = ds.data ?? const <String, HabitState>{};
            final s = habitStats(h, days, today);
            final first = parseDay(_month);
            final offset = first.weekday - 1;
            final count = parseDay(_monthEnd(_month)).day;
            return Scaffold(
              appBar: AppBar(
                title: Text(h.name),
                actions: [
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                NewHabitScreen(deps: deps, habit: h),
                          ),
                        );
                      }
                      if (v == 'archive') {
                        await deps.planner.archiveHabit(
                          h.id,
                          archived: !h.archived,
                        );
                        await deps.reminders.syncHabit(h.id);
                        if (context.mounted && !h.archived) {
                          Navigator.pop(context);
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'archive',
                        child: Text(h.archived ? 'Unarchive' : 'Archive'),
                      ),
                    ],
                  ),
                ],
              ),
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(Space.gutter),
                  children: [
                    Eyebrow(h.frequencyLabel),
                    const SizedBox(height: Space.m),
                    Row(
                      children: [
                        _Stat('Current', '${s.current}', s.unit),
                        _Stat('Longest', '${s.longest}', s.unit),
                        _Stat('Completed', '${s.totalDone}', 'total'),
                      ],
                    ),
                    const SizedBox(height: Space.m),
                    PattyRow(
                      title: 'This week',
                      trailing: Text('${(s.weekRate * 100).round()}%'),
                    ),
                    PattyRow(
                      title: 'Last 30 days',
                      trailing: Text('${(s.monthRate * 100).round()}%'),
                    ),
                    const SizedBox(height: Space.l),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous month',
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => setState(() {
                            final d = DateTime.utc(first.year, first.month - 1);
                            _month = dayKey(d);
                          }),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              DateFormat('MMMM y').format(first),
                              style: t.titleMedium,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => setState(() {
                            final d = DateTime.utc(first.year, first.month + 1);
                            _month = dayKey(d);
                          }),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        for (final d in 'MTWTFSS'.split(''))
                          Expanded(child: Center(child: Eyebrow(d))),
                      ],
                    ),
                    const SizedBox(height: Space.s),
                    GridView.count(
                      crossAxisCount: 7,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      children: [
                        for (var i = 0; i < offset; i++) const SizedBox(),
                        for (var d = 1; d <= count; d++)
                          _Cell(
                            key: ValueKey(
                              'cell-${_month.substring(0, 8)}'
                              '${d.toString().padLeft(2, '0')}',
                            ),
                            day: d,
                            cell: cellFor(
                              h,
                              '${_month.substring(0, 8)}'
                              '${d.toString().padLeft(2, '0')}',
                              today,
                              days['${_month.substring(0, 8)}'
                                  '${d.toString().padLeft(2, '0')}'],
                            ),
                            onTap: () {
                              final key =
                                  '${_month.substring(0, 8)}'
                                  '${d.toString().padLeft(2, '0')}';
                              if (key.compareTo(h.startDate) < 0 ||
                                  key.compareTo(today) > 0) {
                                return;
                              }
                              _cycle(key, days[key]);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.m),
                    Text(
                      'Tap a day: done, then skipped, then clear. A skipped '
                      'day never breaks a streak.',
                      style: t.bodySmall?.copyWith(color: x.ink3),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.unit);
  final String label, value, unit;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        BigNumber(value, unit: unit, small: true),
      ],
    ),
  );
}

class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.day,
    required this.cell,
    required this.onTap,
  });
  final int day;
  final CalendarCell cell;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final (fill, fg, border) = switch (cell) {
      CalendarCell.done => (x.primary, x.onPrimary, x.primary),
      CalendarCell.skipped => (x.sageTint, x.ink2, x.sage),
      CalendarCell.missed => (Colors.transparent, x.ink2, x.hairline),
      CalendarCell.pending => (Colors.transparent, x.ink3, x.hairline),
      CalendarCell.beforeStart => (
        Colors.transparent,
        x.ink3,
        Colors.transparent,
      ),
    };
    final label = switch (cell) {
      CalendarCell.done => 'done',
      CalendarCell.skipped => 'skipped',
      CalendarCell.missed => 'missed',
      CalendarCell.pending => 'pending',
      CalendarCell.beforeStart => 'before start',
    };
    return Semantics(
      label: 'Day $day, $label',
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border),
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg),
          ),
        ),
      ),
    );
  }
}
