import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../domain/habit_grid.dart';
import '../domain/log.dart';

/// One month of the selected habit (or every habit) as day circles: filled
/// when everything scheduled was done, shaded when some was, dashed when
/// skipped, faint when nothing was done. Arrows move between the months the
/// 52-week window covers.
class HabitMonthView extends StatefulWidget {
  const HabitMonthView({super.key, required this.grid, required this.today});
  final HabitGrid grid;
  final String today;

  @override
  State<HabitMonthView> createState() => _HabitMonthViewState();
}

class _HabitMonthViewState extends State<HabitMonthView> {
  late String _month = widget.today.substring(0, 7);

  String get _firstMonth => widget.grid.weeks.first.first.day.substring(0, 7);
  String get _lastMonth => widget.today.substring(0, 7);

  String _shift(int by) {
    final d = DateTime(
      int.parse(_month.substring(0, 4)),
      int.parse(_month.substring(5, 7)) + by,
    );
    return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final text = Theme.of(context).textTheme;
    final cells = {
      for (final w in widget.grid.weeks)
        for (final c in w) c.day: c,
    };
    final first = parseDay('$_month-01');
    final count = DateTime(first.year, first.month + 1, 0).day;
    final canBack = _month.compareTo(_firstMonth) > 0;
    final canNext = _month.compareTo(_lastMonth) < 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('month-prev'),
              tooltip: 'Previous month',
              onPressed: canBack
                  ? () => setState(() => _month = _shift(-1))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy').format(first),
                key: const Key('month-title'),
                textAlign: TextAlign.center,
                style: text.titleMedium,
              ),
            ),
            IconButton(
              key: const Key('month-next'),
              tooltip: 'Next month',
              onPressed: canNext
                  ? () => setState(() => _month = _shift(1))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(child: Text(d, style: text.labelSmall)),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 1; i < first.weekday; i++) const SizedBox.shrink(),
            for (var d = 1; d <= count; d++)
              _Day(
                key: Key('month-day-$_month-${d.toString().padLeft(2, '0')}'),
                n: d,
                day: '$_month-${d.toString().padLeft(2, '0')}',
                cell: cells['$_month-${d.toString().padLeft(2, '0')}'],
                future:
                    '$_month-${d.toString().padLeft(2, '0')}'.compareTo(
                      widget.today,
                    ) >
                    0,
                x: x,
              ),
          ],
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.n,
    required this.day,
    required this.cell,
    required this.future,
    required this.x,
  });
  final int n;
  final String day;
  final GridCell? cell;
  final bool future;
  final PattyTokens x;

  @override
  Widget build(BuildContext context) {
    final c = cell;
    final style = Theme.of(context).textTheme.labelMedium;
    if (c == null || c.kind == CellKind.none || future) {
      return Center(
        child: Text('$n', style: style?.copyWith(color: x.hairline)),
      );
    }
    final full = c.kind == CellKind.level && c.level == 4;
    final fill = c.kind == CellKind.level && c.level > 0
        ? (full ? x.primary : Color.lerp(x.sageTint, x.primary, c.level / 4.5))
        : null;
    final state = c.kind == CellKind.skipped
        ? 'skipped'
        : full
        ? 'all done'
        : c.level > 0
        ? 'partly done'
        : 'not done';
    return Semantics(
      label: '${DateFormat('MMM d').format(parseDay(day))}: $state',
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _DayPainter(
            fill: fill,
            dashed: c.kind == CellKind.skipped,
            edge: x.ink3,
            faint: Color.lerp(x.hairline, x.ink3, .5)!,
            today: c.isToday ? x.ink : null,
          ),
          child: Center(
            child: Text(
              '$n',
              style: style?.copyWith(
                color: full ? x.onPrimary : (fill != null ? x.ink : x.ink2),
                fontWeight: c.isToday ? FontWeight.w700 : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter({
    required this.fill,
    required this.dashed,
    required this.edge,
    required this.faint,
    required this.today,
  });
  final Color? fill, today;
  final bool dashed;
  final Color edge, faint;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = math.min(s.width, s.height) / 2 - 3;
    if (fill != null) {
      canvas.drawCircle(c, r, Paint()..color = fill!);
    } else if (dashed) {
      const n = 14;
      final p = Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < n; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          i * 2 * math.pi / n,
          math.pi / n,
          false,
          p,
        );
      }
    } else {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = faint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    if (today != null) {
      canvas.drawCircle(
        c,
        r + 2.5,
        Paint()
          ..color = today!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_DayPainter o) => true;
}
