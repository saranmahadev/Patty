import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/charts.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/units.dart';
import '../progress/tracker_scaffold.dart';
import '../today/log_actions.dart';
import '../design/tokens.dart';
import '../progress/signatures.dart';
import 'sleep_sheet.dart';

class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => TrackerScaffold(
    deps: deps,
    title: 'Sleep',
    types: const {LogType.sleep},
    body: (context, logs, range) {
      final sleeps = logs.whereType<SleepLog>().toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final mins = [
        for (final s in sleeps) Calc.sleepMinutes(s.bedMinutes, s.wakeMinutes),
      ];
      final avg = Calc.mean(mins.map((e) => e.toDouble()).toList());
      final spread = sleeps.length < 2
          ? null
          : Calc.bedtimeSpreadMinutes([for (final s in sleeps) s.bedMinutes]);
      final q = [
        for (final s in sleeps)
          if (s.quality != null) s.quality!.toDouble(),
      ];
      final target = deps.settings.sleepTargetMin;
      final start = DateTime.parse('${range.from}T00:00:00Z');
      double xOf(SleepLog s) =>
          DateTime.parse('${s.localDay}T00:00:00Z')
              .difference(start)
              .inDays
              .toDouble();
      return [
        SleepSignature(last: sleeps.isEmpty ? null : sleeps.last),
        const SizedBox(height: Space.m),
        Center(
          child: FilledButton(
            onPressed: () => openSleepSheet(context, deps),
            child: const Text('Log last night'),
          ),
        ),
        const SizedBox(height: Space.m),
        StatRow([
          Stat(
            'Average',
            avg == null ? '–' : Units.duration(avg.round()),
            sub: 'target ${Units.duration(target)}',
          ),
          Stat(
            'Consistency',
            spread == null ? '–' : '±${spread.round()}m',
            sub: 'bedtime spread',
          ),
          Stat(
            'Quality',
            q.isEmpty ? '–' : Calc.mean(q)!.toStringAsFixed(1),
            sub: 'out of 5',
          ),
        ]),
        const SectionTitle('Duration vs target'),
        if (sleeps.isEmpty)
          Text(
            'No sleep logged in this period.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          PattyLineChart(
            semanticLabel: 'Sleep duration over time',
            target: target / 60,
            format: (v) => '${v.toStringAsFixed(0)}h',
            series: [
              ChartSeries([
                for (var i = 0; i < sleeps.length; i++)
                  Offset(xOf(sleeps[i]), mins[i] / 60),
              ], dots: sleeps.length < 20),
            ],
          ),
        if (sleeps.length >= 2) ...[
          const SectionTitle('Bedtime and wake-up'),
          PattyLineChart(
            height: 150,
            semanticLabel: 'Bedtime and wake-up times',
            format: (v) => clock(v.round()),
            series: [
              ChartSeries([
                for (final s in sleeps)
                  Offset(xOf(s), Calc.bedtimeAxis(s.bedMinutes).toDouble()),
              ]),
              ChartSeries([
                for (final s in sleeps)
                  Offset(xOf(s), (s.wakeMinutes + 1440).toDouble()),
              ], dashed: true),
            ],
          ),
        ],
        const SectionTitle('History'),
        for (final s in sleeps.reversed)
          PattyRow(
            title: Units.duration(
              Calc.sleepMinutes(s.bedMinutes, s.wakeMinutes),
            ),
            subtitle:
                '${DateFormat('EEE d MMM').format(DateTime.parse('${s.localDay}T00:00:00Z'))} · ${clock(s.bedMinutes)} → ${clock(s.wakeMinutes)}${s.quality == null ? '' : ' · quality ${s.quality}'}',
            onTap: () => openLogActions(context, deps, s),
          ),
      ];
    },
  );
}
