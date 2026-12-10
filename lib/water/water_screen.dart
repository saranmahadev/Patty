import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/charts.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/range.dart';
import '../domain/series.dart';
import '../domain/units.dart';
import '../progress/tracker_scaffold.dart';
import '../today/log_actions.dart';
import 'water_sheet.dart';

class WaterScreen extends StatelessWidget {
  const WaterScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final st = deps.settings;
    final imp = st.imperial;
    final target = st.waterTargetMl;
    String t(num ml) => Units.waterText(ml, imperial: imp);
    return TrackerScaffold(
      deps: deps,
      title: 'Water',
      types: const {LogType.water},
      initial: TimeFilter.d7,
      action: Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: () => openWaterSheet(context, deps),
          child: const Text('Add water'),
        ),
      ),
      body: (context, logs, range) {
        final totals = waterByDay(logs);
        final today = deps.today;
        final todayMl = (totals[today] ?? 0).round();
        final remaining = (target - todayMl).clamp(0, target);
        final met = daysMeeting(totals, target.toDouble(), range);
        final days = range.days;
        final avg = Calc.mean([for (final d in days) totals[d] ?? 0]);
        final todays = logs.whereType<WaterLog>().where(
          (l) => l.localDay == today,
        );
        return [
          const Eyebrow('Today'),
          const SizedBox(height: Space.s),
          BigNumber(
            t(todayMl).split(' ').first,
            unit: t(todayMl).split(' ').last,
          ),
          const SizedBox(height: Space.s),
          Meter(
            Calc.quantityProgress(todayMl.toDouble(), target.toDouble()),
            semanticLabel: 'Water today',
          ),
          const SizedBox(height: Space.s),
          Text(
            '${(Calc.quantityProgress(todayMl.toDouble(), target.toDouble()) * 100).round()}% of ${t(target)} · ${t(remaining)} remaining',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SectionTitle('Consistency'),
          StatRow([
            Stat('Days on target', '$met', sub: 'of ${days.length}'),
            Stat('Daily average', avg == null ? '–' : t(avg.round())),
          ]),
          const SizedBox(height: Space.m),
          if (days.length <= 31)
            PattyBarChart(
              semanticLabel: 'Water per day',
              target: target.toDouble(),
              values: [for (final d in days) totals[d] ?? 0],
              labels: [
                for (final d in days)
                  DateFormat('E').format(parseDay(d)).substring(0, 1),
              ],
            )
          else
            PattyLineChart(
              semanticLabel: 'Water per day',
              target: target.toDouble(),
              format: (v) => '${(v / 1000).toStringAsFixed(1)}L',
              series: [
                ChartSeries([
                  for (var i = 0; i < days.length; i++)
                    Offset(i.toDouble(), totals[days[i]] ?? 0),
                ]),
              ],
            ),
          const SectionTitle('Today\'s entries'),
          if (todays.isEmpty)
            Text(
              'Nothing yet today.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final l in todays)
              PattyRow(
                title: t(l.ml),
                trailing: Text(
                  DateFormat('HH:mm').format(l.local),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => openLogActions(context, deps, l),
              ),
        ];
      },
    );
  }
}
