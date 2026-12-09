import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import '../domain/log.dart';
import 'goal_format.dart';

/// Reads only the goal's own date window and rebuilds when logs change.
class GoalProgressBuilder extends StatelessWidget {
  const GoalProgressBuilder({
    super.key,
    required this.deps,
    required this.goal,
    required this.builder,
  });
  final AppDeps deps;
  final Goal goal;
  final Widget Function(BuildContext, GoalProgress) builder;

  @override
  Widget build(BuildContext context) {
    final today = deps.today;
    final w = goalWindow(goal, today);
    return StreamBuilder<List<Log>>(
      stream: deps.repo.watchBetween(w.from, w.to, types: goalTypes(goal)),
      builder: (context, snap) => builder(
        context,
        evaluateGoal(goal, snap.data ?? const <Log>[], today),
      ),
    );
  }
}

class GoalTile extends StatelessWidget {
  const GoalTile({
    super.key,
    required this.deps,
    required this.goal,
    this.onTap,
  });
  final AppDeps deps;
  final Goal goal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final x = context.tokens;
    return GoalProgressBuilder(
      deps: deps,
      goal: goal,
      builder: (context, p) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(goal.name, style: t.bodyLarge)),
                  Text(
                    '${p.percent}%',
                    style: t.titleMedium?.copyWith(color: x.primary),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                progressLine(goal, p, imperial: deps.settings.imperial),
                style: t.bodySmall,
              ),
              const SizedBox(height: Space.s),
              Meter(p.fraction, semanticLabel: '${goal.name} ${p.percent}%'),
            ],
          ),
        ),
      ),
    );
  }
}
