import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// How a habit stands on a day. Missed is quiet, never red.
enum RingState { due, done, skipped, missed }

/// The habit status mark: an empty ring when due, a filled check when done,
/// a dashed ring with a dash when skipped, a pale ring when missed.
class CheckRing extends StatelessWidget {
  const CheckRing({super.key, required this.state, this.size = 28});
  final RingState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(
        state: state,
        ink: x.ink2,
        faint: x.hairline,
        primary: x.primary,
        onPrimary: x.onPrimary,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.state,
    required this.ink,
    required this.faint,
    required this.primary,
    required this.onPrimary,
  });
  final RingState state;
  final Color ink, faint, primary, onPrimary;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1.5;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    switch (state) {
      case RingState.due:
        canvas.drawCircle(c, r, line..color = ink);
      case RingState.missed:
        canvas.drawCircle(c, r, line..color = faint);
      case RingState.done:
        canvas.drawCircle(c, r, Paint()..color = primary);
        final tick = Path()
          ..moveTo(c.dx - r * .42, c.dy + r * .02)
          ..lineTo(c.dx - r * .1, c.dy + r * .34)
          ..lineTo(c.dx + r * .46, c.dy - r * .3);
        canvas.drawPath(
          tick,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = onPrimary,
        );
      case RingState.skipped:
        line.color = ink;
        final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r));
        for (final m in circle.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 6) {
            canvas.drawPath(m.extractPath(d, (d + 3).clamp(0, m.length)), line);
          }
        }
        canvas.drawLine(
          Offset(c.dx - r * .36, c.dy),
          Offset(c.dx + r * .36, c.dy),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.state != state ||
      o.ink != ink ||
      o.faint != faint ||
      o.primary != primary ||
      o.onPrimary != onPrimary;
}
