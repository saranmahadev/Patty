import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/log_type.dart';
import '../domain/summary.dart';
import 'capture_sheet.dart';

const _order = [
  LogType.weight,
  LogType.food,
  LogType.water,
  LogType.sleep,
  LogType.workout,
  LogType.mood,
];

/// The plus in the top right of Today. It opens a ring of the six trackers.
class QuickLogButton extends StatelessWidget {
  const QuickLogButton({super.key, required this.deps});
  final AppDeps deps;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(Offset.zero) & box.size;
    final picked = await Navigator.of(context).push<LogType>(
      PageRouteBuilder<LogType>(
        opaque: false,
        barrierColor: Colors.transparent,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        pageBuilder: (_, a, _) => _Ring(animation: a, from: from),
      ),
    );
    if (picked != null && context.mounted) {
      await captures[picked]!(context, deps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: 'Quick log',
      onTap: () => _open(context),
      child: GestureDetector(
        key: const Key('quick-log'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: SizedBox(
          width: 48,
          height: 48,
          child: CustomPaint(
            painter: _PlusPainter(
              dots: x.sage,
              core: x.primary,
              on: x.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlusPainter extends CustomPainter {
  _PlusPainter({required this.dots, required this.core, required this.on});
  final Color dots, core, on;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * 21,
        2.2,
        Paint()..color = dots,
      );
    }
    canvas.drawCircle(c, 15, Paint()..color = core);
    final p = Paint()
      ..color = on
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + const Offset(-6, 0), c + const Offset(6, 0), p);
    canvas.drawLine(c + const Offset(0, -6), c + const Offset(0, 6), p);
  }

  @override
  bool shouldRepaint(_PlusPainter o) =>
      o.dots != dots || o.core != core || o.on != on;
}

class _Ring extends StatelessWidget {
  const _Ring({required this.animation, required this.from});
  final Animation<double> animation;
  final Rect from;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final size = MediaQuery.sizeOf(context);
    final hub = Offset(size.width / 2, size.height * .47);
    const radius = 112.0, node = 66.0;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: AnimatedBuilder(
                animation: animation,
                builder: (_, _) => ColoredBox(
                  color: x.ground.withValues(alpha: .92 * animation.value),
                ),
              ),
            ),
          ),
          for (var i = 0; i < _order.length; i++)
            AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final start = i * .07;
                final t = Curves.easeOutBack.transform(
                  Interval(
                    start,
                    math.min(1, start + .58),
                  ).transform(animation.value),
                );
                final a = -math.pi / 2 + i * math.pi / 3;
                final target = hub + Offset(math.cos(a), math.sin(a)) * radius;
                final at = Offset.lerp(from.center, target, t)!;
                final type = _order[i];
                final name = trackerLabel(type);
                return Positioned(
                  left: at.dx - node / 2,
                  top: at.dy - node / 2,
                  child: Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Semantics(
                      container: true,
                      button: true,
                      excludeSemantics: true,
                      label: 'Log ${name.toLowerCase()}',
                      onTap: () => Navigator.of(context).pop(type),
                      child: GestureDetector(
                        key: Key('quick-log-node-${name.toLowerCase()}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(type),
                        child: SizedBox(
                          width: node,
                          height: node,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: x.paper,
                              border: Border.all(color: x.hairline),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  trackerIcons[type],
                                  color: x.primary,
                                  size: 22,
                                ),
                                Text(
                                  name,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 10, color: x.ink2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          Positioned(
            left: from.left,
            top: from.top,
            width: from.width,
            height: from.height,
            child: Semantics(
              container: true,
              button: true,
              excludeSemantics: true,
              label: 'Close quick log',
              onTap: () => Navigator.of(context).pop(),
              child: GestureDetector(
                key: const Key('quick-log-close'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: x.primary,
                    ),
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(Icons.close, size: 18, color: x.onPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
