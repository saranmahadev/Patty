import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/charts.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/series.dart';
import '../domain/summary.dart';
import '../progress/tracker_scaffold.dart';
import '../today/log_actions.dart';
import '../progress/signatures.dart';
import 'mood_face.dart';
import 'mood_sheet.dart';

class MoodScreen extends StatelessWidget {
  const MoodScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => TrackerScaffold(
    deps: deps,
    title: 'Mood',
    types: const {LogType.mood},
    body: (context, logs, range) {
      final x = context.tokens;
      final byDay = moodByDay(logs);
      final days = byDay.keys.toList()..sort();
      final dist = moodDistribution(logs);
      final total = dist.fold(0, (a, b) => a + b);
      final avg = Calc.mean(byDay.values.toList());
      final start = parseDay(range.from);
      final moods = logs.whereType<MoodLog>().toList();
      return [
        MoodSignature(deps: deps, logs: logs, today: deps.today),
        const SizedBox(height: Space.m),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => openMoodSheet(context, deps),
            child: const Text('Log mood'),
          ),
        ),
        const SizedBox(height: Space.m),
        StatRow([
          Stat(
            'Average',
            avg == null ? '–' : avg.toStringAsFixed(1),
            sub: 'out of 5',
          ),
          Stat('Entries', '$total'),
        ]),
        const SectionTitle('Trend'),
        if (days.isEmpty)
          Text(
            'No mood logged in this period.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          PattyLineChart(
            height: 150,
            semanticLabel: 'Daily mood trend',
            format: (v) => v.toStringAsFixed(0),
            series: [
              ChartSeries([
                for (final d in days)
                  Offset(
                    parseDay(d).difference(start).inDays.toDouble(),
                    byDay[d]!,
                  ),
              ], dots: days.length < 20),
            ],
          ),
        const SectionTitle('Distribution'),
        for (var i = 5; i >= 1; i--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Row(
              children: [
                MoodFace(i, size: 24, color: x.ink3),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Meter(
                    total == 0 ? 0 : dist[i - 1] / total,
                    semanticLabel: moodLabels[i - 1],
                  ),
                ),
                const SizedBox(width: Space.m),
                SizedBox(
                  width: 28,
                  child: Text(
                    '${dist[i - 1]}',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        const SectionTitle('History'),
        for (final l in moods)
          PattyRow(
            leading: MoodFace(l.level, size: 28, color: x.primary),
            title: moodLabels[l.level - 1],
            subtitle: [
              l.localDay,
              if (l.energy != null) 'energy ${l.energy}',
              if (l.stress != null) 'stress ${l.stress}',
              if (l.note != null) l.note!,
            ].join(' · '),
            onTap: () => openLogActions(context, deps, l),
          ),
      ];
    },
  );
}
