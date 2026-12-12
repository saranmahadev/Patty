import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/range.dart';
import 'insights_screen.dart';
import 'tracker_figures.dart';
import 'trackers.dart';

/// Progress: one entry per tracker with one figure each, and an icon-only
/// Insights button at the top right.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final today = deps.today;
    return ListenableBuilder(
      listenable: deps.settings,
      builder: (context, _) => StreamBuilder<List<Log>>(
        stream: deps.repo.watchBetween(addDays(today, -30), today),
        builder: (context, snap) {
          final figures = trackerFigures(
            snap.data ?? const <Log>[],
            today: today,
            imperial: deps.settings.imperial,
            waterTargetMl: deps.settings.waterTargetMl,
          );
          return PattyPage(
            eyebrow: 'Progress',
            title: 'Trackers',
            actions: [
              IconButton.filledTonal(
                key: const Key('insights-button'),
                tooltip: 'Insights',
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: const Icon(Icons.lightbulb_outline),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => InsightsScreen(deps: deps),
                  ),
                ),
              ),
            ],
            children: [
              for (final e in trackerScreens.entries)
                PattyRow(
                  leading: Icon(e.value.icon, color: context.tokens.primary),
                  title: e.value.title,
                  subtitle: figures[e.key],
                  trailing: Icon(
                    Icons.chevron_right,
                    color: context.tokens.ink3,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => e.value.screen(deps),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
