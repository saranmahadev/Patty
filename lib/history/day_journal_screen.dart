import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import '../domain/units.dart';
import '../today/timeline.dart';

/// One day as a journal: the summary, every log, and habits for that day.
class DayJournalScreen extends StatelessWidget {
  const DayJournalScreen({super.key, required this.deps, required this.day});
  final AppDeps deps;
  final String day;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('EEEE, MMMM d').format(parseDay(day))),
      ),
      body: SafeArea(
        child: StreamBuilder<List<Log>>(
          stream: deps.repo.watchDay(day),
          builder: (context, snap) {
            final logs = snap.data ?? const <Log>[];
            final s = DaySummary.of(logs);
            final imp = deps.settings.imperial;
            return ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                const Eyebrow('Summary'),
                const SizedBox(height: Space.s),
                if (logs.isEmpty)
                  Text('Nothing was logged on this day.', style: t.bodyMedium)
                else ...[
                  if (s.waterMl > 0)
                    PattyRow(
                      title: 'Water',
                      trailing: Text(Units.waterText(s.waterMl, imperial: imp)),
                    ),
                  if (s.nutrition.kcal > 0)
                    PattyRow(
                      title: 'Calories',
                      trailing: Text('${s.nutrition.kcal.round()} kcal'),
                    ),
                  if (s.sleepMinutes != null)
                    PattyRow(
                      title: 'Sleep',
                      trailing: Text(Units.duration(s.sleepMinutes!)),
                    ),
                  if (s.activeMinutes > 0)
                    PattyRow(
                      title: 'Activity',
                      trailing: Text('${s.activeMinutes} min'),
                    ),
                  if (s.weightKg != null)
                    PattyRow(
                      title: 'Weight',
                      trailing: Text(
                        '${Units.num1(Units.kgToDisplay(s.weightKg!, imperial: imp))} '
                        '${Units.weightUnit(imp)}',
                      ),
                    ),
                  if (s.moodLevel != null)
                    PattyRow(
                      title: 'Mood',
                      trailing: Text('${s.moodLevel!.toStringAsFixed(1)} / 5'),
                    ),
                ],
                if (logs.isNotEmpty) ...[
                  SectionTitle(
                    'Logged',
                    trailing: Text('${logs.length}', style: t.bodySmall),
                  ),
                  Timeline(deps: deps, logs: logs),
                ],
                _Habits(deps: deps, day: day),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Habits extends StatelessWidget {
  const _Habits({required this.deps, required this.day});
  final AppDeps deps;
  final String day;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Habit>>(
    stream: deps.planner.watchHabits(includeArchived: true),
    builder: (context, hs) => StreamBuilder<Map<String, HabitState>>(
      stream: deps.planner.watchHabitsOn(day),
      builder: (context, ds) {
        final states = ds.data ?? const <String, HabitState>{};
        final rows = [
          for (final h in hs.data ?? const <Habit>[])
            if (states.containsKey(h.id)) (h, states[h.id]!),
        ];
        if (rows.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Habits'),
            for (final (h, s) in rows)
              PattyRow(
                title: h.name,
                trailing: Text(s == HabitState.done ? 'Done' : 'Skipped'),
              ),
          ],
        );
      },
    ),
  );
}
