import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../domain/habit_grid.dart';
import '../domain/log.dart';

import 'package:intl/intl.dart' show DateFormat;

const _cell = 12.0, _gap = 3.0, _labels = 16.0;

/// The year grid: weeks across, Monday first, the current week last. A day
/// that is fully done becomes a circle. Skipped days are outlined, missed
/// days are plain empty cells.
class HabitGridView extends StatelessWidget {
  const HabitGridView({super.key, required this.grid, required this.summary});
  final HabitGrid grid;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final width =
        grid.weeks.length * (_cell + _gap) + 28; // room for the last label
    const height = _labels + 7 * (_cell + _gap);
    return Semantics(
      key: const Key('habit-grid'),
      container: true,
      label: summary,
      excludeSemantics: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: CustomPaint(
          size: Size(width, height),
          painter: _GridPainter(
            grid: grid,
            empty: Color.lerp(x.hairline, x.ink3, .45)!,
            low: x.sageTint,
            high: x.primary,
            ink: x.ink,
            outline: x.ink3,
            label: Theme.of(context).textTheme.bodySmall!
                .copyWith(color: x.ink3, fontSize: 10),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.grid,
    required this.empty,
    required this.low,
    required this.high,
    required this.ink,
    required this.outline,
    required this.label,
  });
  final HabitGrid grid;
  final Color empty, low, high, ink, outline;
  final TextStyle label;

  @override
  void paint(Canvas canvas, Size size) {
    var lastMonth = -1;
    for (var w = 0; w < grid.weeks.length; w++) {
      final left = w * (_cell + _gap);
      final first = parseDay(grid.weeks[w].first.day);
      if (first.month != lastMonth && first.day <= 7) {
        lastMonth = first.month;
        final tp = TextPainter(
          text: TextSpan(text: DateFormat('MMM').format(first), style: label),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(left, 0));
      }
      for (var d = 0; d < 7; d++) {
        final c = grid.weeks[w][d];
        if (c.kind == CellKind.none) continue;
        final rect = Rect.fromLTWH(
          left,
          _labels + d * (_cell + _gap),
          _cell,
          _cell,
        );
        switch (c.kind) {
          case CellKind.skipped:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                rect.deflate(.6),
                const Radius.circular(3),
              ),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = outline,
            );
          case CellKind.level:
            if (c.level == 4) {
              canvas.drawCircle(rect.center, _cell / 2, Paint()..color = high);
            } else {
              final color = switch (c.level) {
                0 => empty,
                1 => low,
                2 => Color.lerp(low, high, .45)!,
                _ => Color.lerp(low, high, .75)!,
              };
              canvas.drawRRect(
                RRect.fromRectAndRadius(rect, const Radius.circular(3)),
                Paint()..color = color,
              );
            }
          case CellKind.none:
            break;
        }
        if (c.isToday) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              rect.inflate(1.5),
              const Radius.circular(5),
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter o) => true;
}
