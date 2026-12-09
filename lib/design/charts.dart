import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// One line on a chart. x is a day index, y the measurement.
class ChartSeries {
  const ChartSeries(
    this.points, {
    this.color,
    this.dashed = false,
    this.dots = false,
  });
  final List<Offset> points;
  final Color? color;
  final bool dashed, dots;
}

/// A spoken summary of a line chart: how many points, the latest, lowest
/// and highest value.
String lineSummary(List<ChartSeries> series, String Function(double) f) {
  final pts = series.isEmpty ? const <Offset>[] : series.first.points;
  if (pts.isEmpty) return 'No data';
  final ys = pts.map((p) => p.dy);
  final lo = ys.reduce((a, b) => a < b ? a : b);
  final hi = ys.reduce((a, b) => a > b ? a : b);
  return '${pts.length} points, latest ${f(pts.last.dy)}, '
      'lowest ${f(lo)}, highest ${f(hi)}';
}

/// A spoken summary of a bar chart.
String barSummary(List<double> values, List<String> labels) {
  if (values.isEmpty) return 'No data';
  var hi = 0;
  for (var i = 1; i < values.length; i++) {
    if (values[i] > values[hi]) hi = i;
  }
  String n(double v) =>
      v.toStringAsFixed(v.abs() >= 100 ? 0 : 1).replaceAll(RegExp(r'\.0$'), '');
  final at = hi < labels.length && labels[hi].isNotEmpty
      ? ' on ${labels[hi]}'
      : '';
  return '${values.length} bars, latest ${n(values.last)}, '
      'highest ${n(values[hi])}$at';
}

/// A quiet line chart: hairline grid, labelled ends, optional target rule.
class PattyLineChart extends StatelessWidget {
  const PattyLineChart({
    super.key,
    required this.series,
    this.target,
    this.height = 180,
    this.semanticLabel,
    this.format = _fmt,
  });
  final List<ChartSeries> series;
  final double? target;
  final double height;
  final String? semanticLabel;
  final String Function(double) format;

  static String _fmt(double v) =>
      v.toStringAsFixed(v.abs() >= 100 ? 0 : 1).replaceAll(RegExp(r'\.0$'), '');

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final style = Theme.of(context).textTheme.bodySmall!;
    return Semantics(
      label: semanticLabel ?? 'Line chart',
      value: lineSummary(series, format),
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _LinePainter(series, target, x, style, format),
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.series, this.target, this.x, this.style, this.format);
  final List<ChartSeries> series;
  final double? target;
  final PattyTokens x;
  final TextStyle style;
  final String Function(double) format;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final s in series) ...s.points];
    if (all.isEmpty) return;
    var minY = all.map((p) => p.dy).reduce((a, b) => a < b ? a : b);
    var maxY = all.map((p) => p.dy).reduce((a, b) => a > b ? a : b);
    if (target != null) {
      if (target! < minY) minY = target!;
      if (target! > maxY) maxY = target!;
    }
    if (maxY - minY < 1e-6) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.12;
    minY -= pad;
    maxY += pad;
    final minX = all.map((p) => p.dx).reduce((a, b) => a < b ? a : b);
    var maxX = all.map((p) => p.dx).reduce((a, b) => a > b ? a : b);
    if (maxX == minX) maxX = minX + 1;

    const left = 36.0, bottom = 4.0;
    final w = size.width - left, h = size.height - bottom;
    Offset map(Offset p) => Offset(
      left + (p.dx - minX) / (maxX - minX) * w,
      h - (p.dy - minY) / (maxY - minY) * h,
    );

    final grid = Paint()
      ..color = x.hairline
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final yv = minY + (maxY - minY) * i / 2;
      final y = map(Offset(minX, yv)).dy;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final tp = TextPainter(
        text: TextSpan(text: format(yv), style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }
    if (target != null) {
      final y = map(Offset(minX, target!)).dy;
      final p = Paint()
        ..color = x.ink3
        ..strokeWidth = 1;
      for (var dx = left; dx < size.width; dx += 8) {
        canvas.drawLine(Offset(dx, y), Offset(dx + 4, y), p);
      }
    }
    var i = 0;
    for (final s in series) {
      final color = s.color ?? x.chart[i % x.chart.length];
      i++;
      if (s.points.isEmpty) continue;
      final pts = s.points.map(map).toList();
      final paint = Paint()
        ..color = color
        ..strokeWidth = s.dashed ? 1.5 : 2.25
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
      if (s.dots || pts.length == 1) {
        for (final p in pts) {
          canvas.drawCircle(p, 3, Paint()..color = color);
        }
      }
      canvas.drawCircle(pts.last, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) =>
      o.series != series || o.target != target || o.x != x;
}

/// Daily bars with an optional target rule.
class PattyBarChart extends StatelessWidget {
  const PattyBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.target,
    this.height = 140,
    this.semanticLabel,
  });
  final List<double> values;
  final List<String> labels;
  final double? target;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final style = Theme.of(context).textTheme.bodySmall!;
    return Semantics(
      label: semanticLabel ?? 'Bar chart',
      value: barSummary(values, labels),
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarPainter(values, labels, target, x, style),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.values, this.labels, this.target, this.x, this.style);
  final List<double> values;
  final List<String> labels;
  final double? target;
  final PattyTokens x;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    var maxV = values.reduce((a, b) => a > b ? a : b);
    if (target != null && target! > maxV) maxV = target!;
    if (maxV <= 0) maxV = 1;
    const labelH = 18.0;
    final h = size.height - labelH;
    final slot = size.width / values.length;
    final barW = (slot * 0.55).clamp(2.0, 28.0);
    canvas.drawLine(
      Offset(0, h),
      Offset(size.width, h),
      Paint()..color = x.hairline,
    );
    for (var i = 0; i < values.length; i++) {
      final bh = values[i] / maxV * h;
      final met = target != null && values[i] >= target!;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * slot + (slot - barW) / 2, h - bh, barW, bh),
        const Radius.circular(2),
      );
      canvas.drawRRect(r, Paint()..color = met ? x.primary : x.sage);
      if (labels.length == values.length &&
          (values.length <= 10 || i % 5 == 0)) {
        final tp = TextPainter(
          text: TextSpan(text: labels[i], style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(i * slot + (slot - tp.width) / 2, h + 3));
      }
    }
    if (target != null) {
      final y = h - target! / maxV * h;
      final p = Paint()..color = x.ink3;
      for (var dx = 0.0; dx < size.width; dx += 8) {
        canvas.drawLine(Offset(dx, y), Offset(dx + 4, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.values != values || o.target != target || o.x != x;
}
