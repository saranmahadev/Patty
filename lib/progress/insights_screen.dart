import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/insights.dart';
import '../domain/log.dart';
import '../domain/range.dart';

/// Cross-tracker observations over 30 or 90 days. Patterns, not causes.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final today = deps.today;
    final range = DayRange(addDays(today, 1 - _days), today);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: SafeArea(
        child: StreamBuilder<List<Log>>(
          stream: deps.repo.watchBetween(range.from, range.to),
          builder: (context, snap) {
            final cards = buildInsights(
              snap.data ?? const <Log>[],
              range,
              kcalTarget: deps.settings.kcalTarget,
            );
            return ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                Row(
                  children: [
                    QuickChip(
                      '30 days',
                      selected: _days == 30,
                      onTap: () => setState(() => _days = 30),
                    ),
                    const SizedBox(width: Space.s),
                    QuickChip(
                      '90 days',
                      selected: _days == 90,
                      onTap: () => setState(() => _days = 90),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Text(
                  'Patterns in your own logs. They are observations, not '
                  'medical advice, and they say nothing about what causes '
                  'what.',
                  style: t.bodySmall,
                ),
                for (final i in cards) ...[
                  const SizedBox(height: Space.l),
                  Eyebrow(i.title),
                  const SizedBox(height: Space.xs),
                  Text(
                    i.text,
                    style: i.ready
                        ? t.bodyLarge
                        : t.bodyMedium?.copyWith(color: context.tokens.ink3),
                  ),
                  const SizedBox(height: Space.m),
                  const Hairline(),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
