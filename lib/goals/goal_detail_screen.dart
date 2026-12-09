import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import '../domain/units.dart';
import 'goal_format.dart';
import 'goal_tile.dart';

/// One goal: progress from the logs, and pause, resume, complete or delete.
class GoalDetailScreen extends StatelessWidget {
  const GoalDetailScreen({super.key, required this.deps, required this.goalId});
  final AppDeps deps;
  final String goalId;

  Future<void> _editTarget(BuildContext context, Goal g) async {
    final imp = deps.settings.imperial;
    final c = TextEditingController();
    final typed = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change target'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'New target'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              ctx,
              double.tryParse(c.text.trim().replaceAll(',', '.')),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (typed == null || typed <= 0) return;
    final v = switch (g.metric) {
      GoalMetric.weight => Units.displayToKg(typed, imperial: imp),
      GoalMetric.waist => Units.displayToCm(typed, imperial: imp),
      GoalMetric.water => Units.displayToMl(typed, imperial: imp),
      _ => typed,
    };
    await deps.planner.updateGoal(g.id, target: v);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Goal>>(
    stream: deps.planner.watchGoals(),
    builder: (context, snap) {
      final goals = snap.data ?? const <Goal>[];
      final g = goals.where((x) => x.id == goalId).firstOrNull;
      if (g == null) {
        return Scaffold(appBar: AppBar(), body: const SizedBox());
      }
      final t = Theme.of(context).textTheme;
      final imp = deps.settings.imperial;
      return Scaffold(
        appBar: AppBar(
          title: Text(kindLabel(g.kind)),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'target') await _editTarget(context, g);
                if (v == 'delete') {
                  await deps.planner.deleteGoal(g.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'target', child: Text('Change target')),
                PopupMenuItem(value: 'delete', child: Text('Delete goal')),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: GoalProgressBuilder(
            deps: deps,
            goal: g,
            builder: (context, p) => ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                Eyebrow(g.status.name),
                const SizedBox(height: Space.xs),
                Text(g.name, style: t.headlineMedium),
                const SizedBox(height: Space.l),
                BigNumber(goalValue(g.metric, p.current, imperial: imp)),
                Text(progressLine(g, p, imperial: imp), style: t.bodyMedium),
                const SizedBox(height: Space.m),
                Meter(p.fraction, semanticLabel: '${p.percent}%'),
                const SizedBox(height: Space.xs),
                Text('${p.percent}% progress', style: t.bodySmall),
                const SizedBox(height: Space.l),
                const Hairline(),
                if (g.baseline != null)
                  PattyRow(
                    title: 'Starting value',
                    trailing: Text(
                      goalValue(g.metric, g.baseline!, imperial: imp),
                    ),
                  ),
                PattyRow(title: 'Started', trailing: Text(g.startDate)),
                if (g.targetDate != null)
                  PattyRow(title: 'Target date', trailing: Text(g.targetDate!)),
                if (p.daysMet != null)
                  PattyRow(
                    title: 'Days met, last 7',
                    trailing: Text('${p.daysMet} / 7'),
                  ),
                if (g.completedDate != null)
                  PattyRow(
                    title: 'Completed',
                    trailing: Text(g.completedDate!),
                  ),
                const SizedBox(height: Space.l),
                if (g.status == GoalStatus.active && p.reached)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.m),
                    child: FilledButton(
                      onPressed: () => deps.planner.setGoalStatus(
                        g.id,
                        GoalStatus.completed,
                        today: deps.today,
                      ),
                      child: const Text('Mark as completed'),
                    ),
                  ),
                if (g.status == GoalStatus.active) ...[
                  OutlinedButton(
                    onPressed: () =>
                        deps.planner.setGoalStatus(g.id, GoalStatus.paused),
                    child: const Text('Pause'),
                  ),
                  if (!p.reached)
                    TextButton(
                      onPressed: () => deps.planner.setGoalStatus(
                        g.id,
                        GoalStatus.completed,
                        today: deps.today,
                      ),
                      child: const Text('Complete anyway'),
                    ),
                ],
                if (g.status == GoalStatus.paused)
                  FilledButton(
                    onPressed: () =>
                        deps.planner.setGoalStatus(g.id, GoalStatus.active),
                    child: const Text('Resume'),
                  ),
                if (g.status == GoalStatus.completed)
                  OutlinedButton(
                    onPressed: () =>
                        deps.planner.setGoalStatus(g.id, GoalStatus.active),
                    child: const Text('Reopen'),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
