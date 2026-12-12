import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/habit_week.dart';
import '../domain/habits.dart';
import 'check_ring.dart';
import 'habit_detail_screen.dart';
import 'habit_icons.dart';

/// The tappable ring: tap marks done or undoes it, long press skips or
/// unskips. Screen readers get both actions and the state in words.
class HabitRingButton extends StatelessWidget {
  const HabitRingButton({
    super.key,
    required this.name,
    required this.state,
    required this.onTap,
    required this.onLongPress,
  });
  final String name;
  final HabitState? state;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final word = switch (state) {
      HabitState.done => 'done',
      HabitState.skipped => 'skipped',
      null => 'due',
    };
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: '$name: $word',
      hint: 'Tap to mark done or undo. Long press to skip.',
      onTap: onTap,
      onLongPress: onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: CheckRing(
              state: switch (state) {
                HabitState.done => RingState.done,
                HabitState.skipped => RingState.skipped,
                null => RingState.due,
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// One habit in the week list: ring, name, count, seven dots and the streak.
class WeekHabitRow extends StatelessWidget {
  const WeekHabitRow({super.key, required this.deps, required this.week});
  final AppDeps deps;
  final HabitWeek week;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _streakText() {
    if (week.streak == 0) return '';
    final unit = week.habit.daily ? 'day' : 'week';
    return '${week.streak} $unit streak';
  }

  @override
  Widget build(BuildContext context) {
    final h = week.habit;
    final today = deps.today;
    final x = context.tokens;
    final t = Theme.of(context).textTheme;
    final tdot = week.dots[6];
    final state = switch (tdot) {
      DotKind.done => HabitState.done,
      DotKind.skipped => HabitState.skipped,
      _ => null,
    };
    final summary =
        '${h.name}. This week: ${week.done} of ${week.planned} done'
        '${week.streak > 0 ? ', ${_streakText()}' : ''}.';
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HabitDetailScreen(deps: deps, habit: h),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: x.hairline)),
        ),
        child: Row(
          children: [
            HabitRingButton(
              key: Key('ring-${h.id}'),
              name: h.name,
              state: state,
              onTap: () => deps.planner.setHabitDay(
                h.id,
                today,
                state == HabitState.done ? null : HabitState.done,
              ),
              onLongPress: () => deps.planner.setHabitDay(
                h.id,
                today,
                state == HabitState.skipped ? null : HabitState.skipped,
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: Semantics(
                key: Key('week-dots-${h.id}'),
                container: true,
                excludeSemantics: true,
                label: summary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(habitIcon(h.icon), size: 16, color: x.ink2),
                        const SizedBox(width: Space.xs + 2),
                        Expanded(
                          child: Text(
                            h.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelLarge,
                          ),
                        ),
                        Text(
                          '${week.done}/${week.planned}',
                          key: Key('week-count-${h.id}'),
                          style: t.labelLarge?.copyWith(color: x.ink2),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++) ...[
                          _Dot(kind: week.dots[i], letter: _letters[i]),
                          if (i < 6) const SizedBox(width: 6),
                        ],
                        const Spacer(),
                        if (week.streak > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_fire_department_outlined,
                                size: 14,
                                color: x.ink3,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                _streakText(),
                                key: Key('week-streak-${h.id}'),
                                style: t.bodySmall,
                              ),
                            ],
                          )
                        else
                          Text(
                            '',
                            key: Key('week-streak-${h.id}'),
                            style: t.bodySmall,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.kind, required this.letter});
  final DotKind kind;
  final String letter;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final d = switch (kind) {
      DotKind.done => BoxDecoration(color: x.primary, shape: BoxShape.circle),
      DotKind.today => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: x.ink, width: 1.6),
      ),
      DotKind.missed => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: x.hairline, width: 1.5),
      ),
      DotKind.future => BoxDecoration(color: x.paper, shape: BoxShape.circle),
      DotKind.skipped => null,
    };
    return SizedBox(
      width: 16,
      height: 16,
      child: kind == DotKind.skipped
          ? CustomPaint(painter: _DashPainter(x.ink3))
          : DecoratedBox(decoration: d!),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    final c = size.center(Offset.zero);
    final path = Path()..addOval(Rect.fromCircle(center: c, radius: 7.2));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, (d + 3).clamp(0, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.color != color;
}
