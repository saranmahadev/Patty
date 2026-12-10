import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import 'log_actions.dart';

/// Today's logs in order, newest first, one hairline row each.
class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.deps, required this.logs});
  final AppDeps deps;
  final List<Log> logs;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final l in logs)
        Builder(
          builder: (context) {
            final d = describeLog(l, imperial: deps.settings.imperial);
            return PattyRow(
              title: d.title,
              subtitle: d.detail,
              trailing: Text(
                DateFormat('HH:mm').format(l.local),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              onTap: () => openLogActions(context, deps, l),
            );
          },
        ),
    ],
  );
}
