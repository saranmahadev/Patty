import 'package:material_ui/material_ui.dart';

/// A mood face drawn as line art (level 1 very low .. 5 great).
class MoodFace extends StatelessWidget {
  const MoodFace(this.level, {super.key, required this.color, this.size = 40});
  final int level;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _FacePainter(level, color));
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.level, this.color);
  final int level;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.055
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;
    final c = s.center(Offset.zero);
    canvas.drawCircle(c, s.width * 0.46, stroke);
    canvas.drawCircle(
      Offset(s.width * 0.34, s.height * 0.40),
      s.width * 0.04,
      fill,
    );
    canvas.drawCircle(
      Offset(s.width * 0.66, s.height * 0.40),
      s.width * 0.04,
      fill,
    );
    // Mouth: curvature runs from -1 (frown) to +1 (smile).
    final k = (level - 3) / 2;
    final y = s.height * 0.68;
    final w = s.width * 0.26;
    final path = Path()..moveTo(c.dx - w, y);
    if (level == 5) {
      path.quadraticBezierTo(c.dx, y + s.height * 0.22, c.dx + w, y);
      path.close();
      canvas.drawPath(path, stroke);
      return;
    }
    path.quadraticBezierTo(c.dx, y + k * s.height * 0.16, c.dx + w, y);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_FacePainter o) => o.level != level || o.color != color;
}
