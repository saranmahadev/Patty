import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import 'insights_screen.dart';
import 'trackers.dart';

/// Progress: one history view per tracker (insights join in a later phase).
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => PattyPage(
    eyebrow: 'Progress',
    title: 'Trackers',
    children: [
      PattyRow(
        leading: Icon(Icons.insights_outlined, color: context.tokens.primary),
        title: 'Insights',
        subtitle: 'Patterns across your trackers',
        trailing: Icon(Icons.chevron_right, color: context.tokens.ink3),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => InsightsScreen(deps: deps)),
        ),
      ),
      for (final e in trackerScreens.values)
        PattyRow(
          leading: Icon(e.icon, color: context.tokens.primary),
          title: e.title,
          trailing: Icon(Icons.chevron_right, color: context.tokens.ink3),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => e.screen(deps))),
        ),
    ],
  );
}
