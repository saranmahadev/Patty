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
import '../domain/units.dart';
import '../photos/photo_widgets.dart';
import '../progress/signatures.dart';
import '../progress/tracker_scaffold.dart';
import '../today/log_actions.dart';
import 'measurement_sheet.dart';

/// Body: weight, trend, BMI, target, measurements.
class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final st = deps.settings;
    final imp = st.imperial;
    String w(double kg) => Units.num1(Units.kgToDisplay(kg, imperial: imp));
    return TrackerScaffold(
      deps: deps,
      title: 'Body',
      types: const {LogType.weight, LogType.measurement},
      action: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          onPressed: () => openMeasurementSheet(context, deps),
          child: const Text('Measure'),
        ),
      ),
      body: (context, logs, range) {
        final byDay = weightByDay(logs);
        final days = byDay.keys.toList()..sort();
        final avg = rollingMean(byDay);
        final current = days.isEmpty ? null : byDay[days.last]!;
        final change = changeOver(byDay);
        final trend = days.isEmpty ? null : avg[days.last];
        final bmi = (current != null && st.heightCm != null)
            ? Calc.bmi(weightKg: current, heightCm: st.heightCm!)
            : null;
        final start = parseDay(range.from);
        Offset pt(String d, double v) => Offset(
          parseDay(d).difference(start).inDays.toDouble(),
          Units.kgToDisplay(v, imperial: imp),
        );
        final target = st.weightTargetKg;
        final trends = measurementTrends(logs);
        final fat =
            logs
                .whereType<WeightLog>()
                .where((l) => l.bodyFatPct != null)
                .toList()
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        final weights = logs.whereType<WeightLog>().toList();
        return [
          BodySignature(
            deps: deps,
            startKg: days.isEmpty ? null : byDay[days.first],
            currentKg: current,
            targetKg: target,
          ),
          const SizedBox(height: Space.m),
          StatRow([
            Stat(
              'Current weight',
              current == null ? '–' : w(current),
              unit: Units.weightUnit(imp),
            ),
            Stat(
              'Change',
              change == null
                  ? '–'
                  : '${change > 0 ? '+' : ''}${Units.num1(Units.kgToDisplay(change, imperial: imp))}',
              unit: Units.weightUnit(imp),
              sub: range.length == 1 ? null : 'in ${range.length} days',
            ),
            Stat(
              '7-day average',
              trend == null ? '–' : w(trend),
              unit: Units.weightUnit(imp),
            ),
            Stat(
              'BMI',
              bmi == null ? '–' : Units.num1(bmi),
              sub: st.heightCm == null ? 'Add height in Settings' : null,
            ),
          ]),
          const SectionTitle('Weight'),
          if (days.isEmpty)
            Text(
              'No weight logged in this period.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            PattyLineChart(
              semanticLabel: 'Weight over ${range.length} days',
              target: target == null
                  ? null
                  : Units.kgToDisplay(target, imperial: imp),
              series: [
                ChartSeries([
                  for (final d in days) pt(d, byDay[d]!),
                ], dots: days.length < 15),
                ChartSeries([
                  for (final d in days) pt(d, avg[d]!),
                ], dashed: true),
              ],
            ),
          if (target != null && current != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                '${w(current)} of ${w(target)} ${Units.weightUnit(imp)} target',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (fat.isNotEmpty) ...[
            const SectionTitle('Body fat'),
            PattyLineChart(
              height: 120,
              semanticLabel: 'Body fat over time',
              format: (v) => '${v.toStringAsFixed(1)}%',
              series: [
                ChartSeries([
                  for (final l in fat)
                    Offset(
                      parseDay(l.localDay).difference(start).inDays.toDouble(),
                      l.bodyFatPct!,
                    ),
                ], dots: true),
              ],
            ),
          ],
          ProgressPhotosSection(deps: deps),
          const SectionTitle('Measurements'),
          if (trends.isEmpty)
            Text(
              'No measurements yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final t in trends)
              PattyRow(
                title: siteLabel(t.site),
                subtitle: t.change == null
                    ? null
                    : '${t.change! > 0 ? '+' : ''}${Units.num1(Units.cmToDisplay(t.change!, imperial: imp))} ${Units.lengthUnit(imp)} since first',
                trailing: Text(
                  '${Units.num1(Units.cmToDisplay(t.latest, imperial: imp))} ${Units.lengthUnit(imp)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
          const SectionTitle('History'),
          for (final l in [
            ...weights,
            ...logs.whereType<MeasurementLog>(),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
            PattyRow(
              title: describeLog(l, imperial: imp).title,
              subtitle: l.localDay,
              trailing: Text(describeLog(l, imperial: imp).detail),
              onTap: () => openLogActions(context, deps, l),
            ),
        ];
      },
    );
  }
}
