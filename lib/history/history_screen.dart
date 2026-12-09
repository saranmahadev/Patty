import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import 'day_journal_screen.dart';

String _typeLabel(LogType t) => switch (t) {
  LogType.water => 'water',
  LogType.weight => 'weight',
  LogType.measurement => 'measurement',
  LogType.mood => 'mood',
  LogType.sleep => 'sleep',
  LogType.workout => 'workout',
  LogType.food => 'food',
};

/// One calendar for every tracker. Pick a day to open its journal.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late String _month = '${widget.deps.today.substring(0, 7)}-01';

  String _key(int d) =>
      '${_month.substring(0, 8)}${d.toString().padLeft(2, '0')}';

  void _shift(int n) {
    final f = parseDay(_month);
    setState(() => _month = dayKey(DateTime.utc(f.year, f.month + n)));
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final x = context.tokens;
    final t = Theme.of(context).textTheme;
    final first = parseDay(_month);
    final count = DateTime.utc(first.year, first.month + 1, 0).day;
    final offset = first.weekday - 1;
    final today = deps.today;
    return PattyPage(
      eyebrow: 'History',
      title: 'Journal',
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _shift(-1),
            ),
            Expanded(
              child: Center(
                child: Text(
                  DateFormat('MMMM y').format(first),
                  style: t.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _shift(1),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in 'MTWTFSS'.split(''))
              Expanded(child: Center(child: Eyebrow(d))),
          ],
        ),
        const SizedBox(height: Space.s),
        StreamBuilder<Map<String, Set<LogType>>>(
          stream: deps.repo.watchActiveDays(_key(1), _key(count)),
          builder: (context, snap) {
            final active = snap.data ?? const <String, Set<LogType>>{};
            return GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              children: [
                for (var i = 0; i < offset; i++) const SizedBox(),
                for (var d = 1; d <= count; d++)
                  _DayCell(
                    day: d,
                    key: ValueKey('day-${_key(d)}'),
                    types: active[_key(d)] ?? const {},
                    isToday: _key(d) == today,
                    future: _key(d).compareTo(today) > 0,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            DayJournalScreen(deps: deps, day: _key(d)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: Space.m),
        Text(
          'A dot marks a day with entries. Tap a day to open its journal.',
          style: t.bodySmall?.copyWith(color: x.ink3),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.types,
    required this.isToday,
    required this.future,
    required this.onTap,
  });
  final int day;
  final Set<LogType> types;
  final bool isToday, future;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final names = (types.map(_typeLabel).toList()..sort()).join(', ');
    return Semantics(
      excludeSemantics: true,
      button: !future,
      label: 'Day $day, ${types.isEmpty ? 'no entries' : names}',
      child: InkWell(
        onTap: future ? null : onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: isToday ? x.primary : x.hairline),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: future ? x.ink3 : x.ink),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (types.isNotEmpty)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: x.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (types.length > 1) ...[
                    const SizedBox(width: 2),
                    Text(
                      '${types.length}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
