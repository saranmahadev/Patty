import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/time_filter_bar.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/range.dart';

typedef TrackerBody = List<Widget> Function(
  BuildContext context,
  List<Log> logs,
  DayRange range,
);

/// A tracker's progress screen: back button, title, an action, the shared
/// time filter, and content built from the logs in range.
class TrackerScaffold extends StatefulWidget {
  const TrackerScaffold({
    super.key,
    required this.deps,
    required this.title,
    required this.types,
    required this.body,
    this.action,
    this.initial = TimeFilter.d30,
  });
  final AppDeps deps;
  final String title;
  final Set<LogType> types;
  final TrackerBody body;
  final Widget? action;
  final TimeFilter initial;

  @override
  State<TrackerScaffold> createState() => _TrackerScaffoldState();
}

class _TrackerScaffoldState extends State<TrackerScaffold> {
  late TimeFilter _filter = widget.initial;
  DayRange? _custom;

  @override
  Widget build(BuildContext context) {
    final today = widget.deps.today;
    // All time reads from the start; other filters read their window.
    final from = _filter == TimeFilter.all
        ? '1970-01-01'
        : rangeFor(_filter, today, custom: _custom).from;
    final to = _filter == TimeFilter.custom ? (_custom?.to ?? today) : today;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: StreamBuilder<List<Log>>(
          stream: widget.deps.repo.watchBetween(from, to, types: widget.types),
          builder: (context, snap) {
            final logs = snap.data ?? const <Log>[];
            final earliest = logs.isEmpty
                ? null
                : logs
                      .map((l) => l.localDay)
                      .reduce((a, b) => a.compareTo(b) < 0 ? a : b);
            final range = rangeFor(
              _filter,
              today,
              earliest: earliest,
              custom: _custom,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.gutter,
                Space.s,
                Space.gutter,
                Space.xxl,
              ),
              children: [
                ?widget.action,
                const SizedBox(height: Space.s),
                TimeFilterBar(
                  filter: _filter,
                  custom: _custom,
                  today: today,
                  onChanged: (f, c) => setState(() {
                    _filter = f;
                    _custom = c;
                  }),
                ),
                const SizedBox(height: Space.l),
                ...widget.body(context, logs, range),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A labelled figure for stat rows.
class Stat extends StatelessWidget {
  const Stat(this.label, this.value, {super.key, this.unit, this.sub});
  final String label, value;
  final String? unit, sub;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Eyebrow(label),
      const SizedBox(height: Space.xs),
      BigNumber(value, unit: unit, small: true),
      if (sub != null) Text(sub!, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class StatRow extends StatelessWidget {
  const StatRow(this.stats, {super.key});
  final List<Widget> stats;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.l,
    runSpacing: Space.m,
    children: [for (final s in stats) SizedBox(width: 140, child: s)],
  );
}
