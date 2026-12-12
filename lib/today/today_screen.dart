import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/age.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import '../domain/units.dart';
import '../domain/calc.dart';
import '../settings/app_settings.dart';
import '../progress/trackers.dart';
import '../goals/today_planner.dart';
import '../health/health_screens.dart';
import 'quick_log.dart';
import 'timeline.dart';

/// The dashboard: how am I doing today, what have I logged.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final day = deps.today;
    return ListenableBuilder(
      listenable: deps.settings,
      builder: (context, _) => StreamBuilder<List<Log>>(
        stream: deps.repo.watchDay(day),
        builder: (context, snap) {
          final logs = snap.data ?? const <Log>[];
          final s = DaySummary.of(logs);
          return PattyPage(
            eyebrow: deps.settings.name.isEmpty
                ? 'Today'
                : '${greetingFor(deps.nowLocal.hour)}, ${deps.settings.name}',
            title: DateFormat('EEEE, MMMM d').format(parseDay(day)),
            actions: [QuickLogButton(deps: deps)],
            children: [
              const Eyebrow('Daily overview'),
              const SizedBox(height: Space.m),
              _Overview(summary: s, deps: deps),
              StreamBuilder<int>(
                stream: deps.health.watchPending(),
                builder: (context, p) {
                  final n = p.data ?? 0;
                  if (n == 0) return const SizedBox.shrink();
                  return PattyRow(
                    key: const Key('hc-today-row'),
                    title: '$n new from Health Connect',
                    subtitle: 'Waiting for you to accept or skip',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: context.tokens.ink3,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => IncomingScreen(deps: deps),
                      ),
                    ),
                  );
                },
              ),
              TodayGoal(deps: deps),
              SectionTitle(
                'Logged today',
                trailing: Text(
                  '${logs.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (logs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.m),
                  child: Text(
                    'Nothing logged yet. Tap the plus to log.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              else
                Timeline(deps: deps, logs: logs),
            ],
          );
        },
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.summary, required this.deps});
  final DaySummary summary;
  final AppDeps deps;

  AppSettings get settings => deps.settings;

  VoidCallback? _open(BuildContext context, String key) {
    final e = trackerScreens[key];
    if (e == null) return null;
    return () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => e.screen(deps)));
  }

  @override
  Widget build(BuildContext context) {
    final imp = settings.imperial;
    final tiles = <Widget>[];
    for (final m in settings.dashboard) {
      switch (m) {
        case DashboardMetric.water:
          tiles.add(
            _Tile(
              onTap: _open(context, 'water'),
              label: 'Water',
              value: Units.waterText(
                summary.waterMl,
                imperial: imp,
              ).split(' ').first,
              unit: Units.waterText(
                summary.waterMl,
                imperial: imp,
              ).split(' ').last,
              sub:
                  'of ${Units.waterText(settings.waterTargetMl, imperial: imp)}',
              progress: Calc.quantityProgress(
                summary.waterMl.toDouble(),
                settings.waterTargetMl.toDouble(),
              ),
            ),
          );
        case DashboardMetric.calories:
          tiles.add(
            _Tile(
              onTap: _open(context, 'nutrition'),
              label: 'Calories',
              value: NumberFormat.decimalPattern().format(
                summary.nutrition.kcal.round(),
              ),
              sub:
                  'of ${NumberFormat.decimalPattern().format(settings.kcalTarget.round())} kcal',
              progress: Calc.quantityProgress(
                summary.nutrition.kcal,
                settings.kcalTarget,
              ),
            ),
          );
        case DashboardMetric.sleep:
          tiles.add(
            _Tile(
              onTap: _open(context, 'sleep'),
              label: 'Sleep',
              value: summary.sleepMinutes == null
                  ? '–'
                  : Units.duration(summary.sleepMinutes!),
              sub: 'Last night',
            ),
          );
        case DashboardMetric.activity:
          tiles.add(
            _Tile(
              onTap: _open(context, 'workout'),
              label: 'Activity',
              value: '${summary.activeMinutes}',
              unit: 'min',
              sub: 'Today',
            ),
          );
        case DashboardMetric.weight:
          tiles.add(
            _Tile(
              onTap: _open(context, 'body'),
              label: 'Weight',
              value: summary.weightKg == null
                  ? '–'
                  : Units.num1(
                      Units.kgToDisplay(summary.weightKg!, imperial: imp),
                    ),
              unit: Units.weightUnit(imp),
              sub: 'Latest today',
            ),
          );
        case DashboardMetric.mood:
          tiles.add(
            _Tile(
              onTap: _open(context, 'mood'),
              label: 'Mood',
              value: summary.moodLevel == null
                  ? '–'
                  : moodLabels[summary.moodLevel!.round() - 1],
              sub: 'Today',
            ),
          );
      }
    }
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - Space.l) / 2;
        return Wrap(
          spacing: Space.l,
          runSpacing: Space.l,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    this.unit,
    this.sub,
    this.progress,
    this.onTap,
  });
  final VoidCallback? onTap;
  final String label, value;
  final String? unit, sub;
  final double? progress;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.s),
        BigNumber(value, unit: unit, small: true),
        if (sub != null)
          Text(sub!, style: Theme.of(context).textTheme.bodySmall),
        if (progress != null) ...[
          const SizedBox(height: Space.s),
          Meter(progress!, semanticLabel: label),
        ],
      ],
    ),
  );
}
