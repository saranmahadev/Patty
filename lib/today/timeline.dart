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
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>>(
    future: deps.health.sourcesFor([for (final l in logs) l.id]),
    builder: (context, snap) => Column(
      children: [
        for (final l in logs)
          Builder(
            builder: (context) {
              final d = describeLog(l, imperial: deps.settings.imperial);
              final from = snap.data?[l.id];
              final detail = from == null
                  ? d.detail
                  : [
                      if (d.detail.isNotEmpty) d.detail,
                      'from $from',
                    ].join(' · ');
              return PattyRow(
                title: d.title,
                subtitle: detail,
                trailing: Text(
                  DateFormat('HH:mm').format(l.local),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => openLogActions(context, deps, l),
              );
            },
          ),
      ],
    ),
  );
}
