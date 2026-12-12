import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/charts.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/summary.dart';
import '../domain/units.dart';
import '../domain/workout_stats.dart';
import '../progress/signatures.dart';
import '../progress/tracker_scaffold.dart';
import '../today/log_actions.dart';
import 'exercise_library_screen.dart';
import 'workout_sheet.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  String? _exercise;

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return TrackerScaffold(
      deps: deps,
      title: 'Workout',
      types: const {LogType.workout},
      action: Row(
        children: [
          FilledButton(
            onPressed: () => openWorkoutSheet(context, deps),
            child: const Text('Log workout'),
          ),
          const SizedBox(width: Space.s),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ExerciseLibraryScreen(deps: deps),
              ),
            ),
            child: const Text('Exercises'),
          ),
        ],
      ),
      body: (context, logs, range) {
        final weeks = workoutWeeks(logs, range);
        final nWeeks = weeks.isEmpty ? 1 : weeks.length;
        final sessions = logs.whereType<WorkoutLog>().length;
        final minutes = weeks.fold(0, (a, w) => a + w.minutes);
        final km = weeks.fold(0.0, (a, w) => a + w.distanceKm);
        final used = exercisesUsed(logs);
        final ex = used.contains(_exercise)
            ? _exercise
            : (used.isEmpty ? null : used.first);
        final top = ex == null
            ? const <String, double>{}
            : topWeightByDay(logs, ex);
        final topDays = top.keys.toList()..sort();
        final start = parseDay(range.from);
        return [
          WorkoutSignature(
            logs: logs.whereType<WorkoutLog>().toList(),
            today: deps.today,
          ),
          const SizedBox(height: Space.m),
          StatRow([
            Stat('Sessions / week', (sessions / nWeeks).toStringAsFixed(1)),
            Stat('Minutes / week', '${(minutes / nWeeks).round()}'),
            Stat('Distance', Units.num1(km), unit: 'km'),
            Stat(
              'Active days',
              '${activeDays(logs)}',
              sub: 'of ${range.length}',
            ),
          ]),
          const SectionTitle('Minutes per week'),
          if (sessions == 0)
            Text(
              'No workouts in this period.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            PattyBarChart(
              semanticLabel: 'Active minutes per week',
              values: [for (final w in weeks) w.minutes.toDouble()],
              labels: [
                for (final w in weeks)
                  DateFormat('d/M').format(parseDay(w.weekStart)),
              ],
            ),
          if (used.isNotEmpty) ...[
            const SectionTitle('Strength progression'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final e in used.take(8)) ...[
                    QuickChip(
                      e,
                      selected: e == ex,
                      onTap: () => setState(() => _exercise = e),
                    ),
                    const SizedBox(width: Space.s),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.m),
            if (topDays.isNotEmpty)
              PattyLineChart(
                height: 140,
                semanticLabel: 'Top weight for $ex',
                format: (v) => '${Units.num1(v)} kg',
                series: [
                  ChartSeries([
                    for (final d in topDays)
                      Offset(
                        parseDay(d).difference(start).inDays.toDouble(),
                        top[d]!,
                      ),
                  ], dots: true),
                ],
              ),
          ],
          const SectionTitle('History'),
          for (final l in logs.whereType<WorkoutLog>())
            PattyRow(
              title: l.name ?? workoutLabel(l.kind),
              subtitle: [
                l.localDay,
                '${l.durationMin} min',
                if (l.distanceKm != null) '${Units.num1(l.distanceKm!)} km',
                if (paceOf(l) != null) paceText(paceOf(l)!),
                if (l.sets.isNotEmpty)
                  '${l.sets.length} sets · ${Units.num1(sessionVolume(l))} kg volume',
              ].join(' · '),
              onTap: () => openLogActions(context, deps, l),
            ),
        ];
      },
    );
  }
}
