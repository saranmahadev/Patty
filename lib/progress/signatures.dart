import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/range.dart';
import '../domain/series.dart';
import '../domain/summary.dart' show moodLabels;
import '../settings/settings_widgets.dart' show clock;
import '../domain/units.dart';
import '../mood/mood_face.dart';
import '../water/water_sheet.dart';

/// The top section of each tracker screen. Every tracker has its own shape
/// (a journey track, a ring, a glass, a dial, a week board, faces), so the
/// six screens do not share one template.

Widget _summary(String label, Widget child) => Semantics(
  label: label,
  container: true,
  child: ExcludeSemantics(child: child),
);

// ---- Body: journey and weigh-in -------------------------------------------

class BodySignature extends StatefulWidget {
  const BodySignature({
    super.key,
    required this.deps,
    required this.startKg,
    required this.currentKg,
    required this.targetKg,
  });
  final AppDeps deps;
  final double? startKg, currentKg, targetKg;

  @override
  State<BodySignature> createState() => _BodySignatureState();
}

class _BodySignatureState extends State<BodySignature> {
  double? _edited; // display units; null follows the latest weight

  bool get _imp => widget.deps.settings.imperial;

  double get _value =>
      _edited ??
      (widget.currentKg == null
          ? (_imp ? 150.0 : 70.0)
          : double.parse(
              Units.kgToDisplay(
                widget.currentKg!,
                imperial: _imp,
              ).toStringAsFixed(1),
            ));

  void _step(double d) =>
      setState(() => _edited = ((_value + d) * 10).roundToDouble() / 10);

  Future<void> _save() async {
    final kg = Units.displayToKg(_value, imperial: _imp);
    await widget.deps.repo.createWeight(kg);
    if (mounted) setState(() => _edited = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    String show(double kg) => Units.num1(Units.kgToDisplay(kg, imperial: _imp));
    final unit = Units.weightUnit(_imp);
    final s = widget.startKg, c = widget.currentKg, g = widget.targetKg;
    final desc = [
      if (s != null) 'start ${show(s)}',
      if (c != null) 'now ${show(c)}',
      if (g != null) 'goal ${show(g)}',
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Your journey'),
        const SizedBox(height: Space.s),
        _summary(
          'Journey in $unit: $desc',
          SizedBox(
            height: 64,
            child: CustomPaint(
              painter: _JourneyPainter(
                start: s,
                now: c,
                goal: g,
                track: t.hairline,
                done: t.primary,
                dot: t.ink,
                goalColor: t.sage,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s == null ? '' : 'Start ${show(s)}',
                    style: text.bodySmall,
                  ),
                  Text(
                    c == null ? '' : 'Now ${show(c)}',
                    style: text.bodySmall,
                  ),
                  Text(
                    g == null ? '' : 'Goal ${show(g)}',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            IconButton.outlined(
              key: const Key('weigh-minus'),
              tooltip: 'Less',
              onPressed: () => _step(-0.1),
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Center(child: BigNumber(Units.num1(_value), unit: unit)),
            ),
            IconButton.outlined(
              key: const Key('weigh-plus'),
              tooltip: 'More',
              onPressed: () => _step(0.1),
              icon: const Icon(Icons.add),
            ),
            const SizedBox(width: Space.s),
            FilledButton(
              key: const Key('weigh-save'),
              onPressed: _save,
              child: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }
}

class _JourneyPainter extends CustomPainter {
  _JourneyPainter({
    required this.start,
    required this.now,
    required this.goal,
    required this.track,
    required this.done,
    required this.dot,
    required this.goalColor,
  });
  final double? start, now, goal;
  final Color track, done, dot, goalColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * 0.35;
    final line = Paint()
      ..color = track
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(6, y), Offset(size.width - 6, y), line);
    if (start == null || now == null) return;
    var f = 0.0;
    if (goal != null && (start! - goal!).abs() > 1e-9) {
      f = ((start! - now!) / (start! - goal!)).clamp(0.0, 1.0);
    }
    final w = size.width - 12;
    final nowX = 6 + (goal == null ? 0.0 : f * w);
    canvas.drawLine(
      Offset(6, y),
      Offset(nowX, y),
      Paint()
        ..color = done
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(6, y), 5, Paint()..color = done);
    canvas.drawCircle(Offset(nowX, y), 7, Paint()..color = dot);
    if (goal != null) {
      canvas.drawCircle(
        Offset(size.width - 6, y),
        6,
        Paint()
          ..color = goalColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_JourneyPainter o) =>
      o.start != start || o.now != now || o.goal != goal;
}

// ---- Nutrition: calorie ring and macro bars --------------------------------

class NutritionSignature extends StatelessWidget {
  const NutritionSignature({
    super.key,
    required this.today,
    required this.kcalTarget,
    required this.proteinTarget,
  });
  final Nutrition today;
  final double kcalTarget, proteinTarget;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final rows = [
      ('Protein', today.protein),
      ('Carbs', today.carbs),
      ('Fat', today.fat),
      ('Fibre', today.fiber),
    ];
    final top = rows.map((r) => r.$2).fold(0.0, math.max);
    // The ring grows with the text size so its labels always fit.
    final ring = math.max(120.0, MediaQuery.textScalerOf(context).scale(84));
    return _summary(
      'Today: ${today.kcal.round()} of ${kcalTarget.round()} kilocalories, '
      '${today.protein.round()} grams protein',
      Row(
        children: [
          SizedBox(
            width: ring,
            height: ring,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: Calc.quantityProgress(today.kcal, kcalTarget),
                    strokeWidth: 10,
                    color: t.primary,
                    backgroundColor: t.hairline,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${today.kcal.round()}', style: text.headlineSmall),
                    Text(
                      'of ${kcalTarget.round()} kcal',
                      style: text.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(
              children: [
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xs),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          child: Text(r.$1, style: text.bodySmall),
                        ),
                        Expanded(child: Meter(top == 0 ? 0 : r.$2 / top)),
                        SizedBox(
                          width: 44,
                          child: Text(
                            '${r.$2.round()} g',
                            textAlign: TextAlign.end,
                            style: text.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Water: a glass that fills ----------------------------------------------

class WaterSignature extends StatelessWidget {
  const WaterSignature({super.key, required this.deps, required this.todayMl});
  final AppDeps deps;
  final int todayMl;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final st = deps.settings;
    final imp = st.imperial;
    final target = st.waterTargetMl;
    String w(num ml) => Units.waterText(ml, imperial: imp);
    final f = Calc.quantityProgress(todayMl.toDouble(), target.toDouble());
    final remaining = (target - todayMl).clamp(0, target);
    final parts = w(todayMl).split(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summary(
          'Water today: ${w(todayMl)} of ${w(target)}, ${(f * 100).round()} percent',
          Row(
            children: [
              SizedBox(
                width: 84,
                height: 120,
                child: CustomPaint(
                  painter: _GlassPainter(f, t.ink3, t.sage, t.sageTint),
                ),
              ),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Today'),
                    BigNumber(parts.first, unit: parts.last),
                    const SizedBox(height: Space.xs),
                    Text(
                      '${(f * 100).round()}% of ${w(target)} · ${w(remaining)} remaining',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final ml in st.servingsMl)
              ActionChip(
                key: Key('water-add-$ml'),
                label: Text('+ ${w(ml)}'),
                onPressed: () => deps.repo.createWater(ml),
              ),
            ActionChip(
              key: const Key('water-custom'),
              label: const Text('Custom'),
              onPressed: () => openWaterSheet(context, deps),
            ),
          ],
        ),
      ],
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.fraction, this.outline, this.water, this.empty);
  final double fraction;
  final Color outline, water, empty;

  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width * 0.08, 2)
      ..lineTo(s.width * 0.92, 2)
      ..lineTo(s.width * 0.78, s.height - 2)
      ..lineTo(s.width * 0.22, s.height - 2)
      ..close();
    canvas.drawPath(path, Paint()..color = empty);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTRB(0, s.height * (1 - fraction), s.width, s.height),
      Paint()..color = water,
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter o) => o.fraction != fraction;
}

// ---- Sleep: a 24-hour dial ----------------------------------------------------

class SleepSignature extends StatelessWidget {
  const SleepSignature({super.key, required this.last});
  final SleepLog? last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final l = last;
    final mins = l == null
        ? null
        : Calc.sleepMinutes(l.bedMinutes, l.wakeMinutes);
    return _summary(
      l == null
          ? 'No sleep logged yet'
          : 'Last night ${Units.duration(mins!)}, ${clock(l.bedMinutes)} to ${clock(l.wakeMinutes)}',
      Center(
        child: SizedBox(
          width: 180,
          height: 180,
          child: CustomPaint(
            painter: _DialPainter(
              bed: l?.bedMinutes,
              wake: l?.wakeMinutes,
              track: t.hairline,
              arc: t.primary,
              tick: t.ink3,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mins == null ? '–' : Units.duration(mins),
                    style: text.headlineMedium,
                  ),
                  Text(
                    l == null
                        ? 'Log last night'
                        : '${clock(l.bedMinutes)} → ${clock(l.wakeMinutes)}',
                    style: text.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.bed,
    required this.wake,
    required this.track,
    required this.arc,
    required this.tick,
  });
  final int? bed, wake;
  final Color track, arc, tick;

  double _angle(int minutes) => minutes / 1440 * 2 * math.pi - math.pi / 2;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2 - 10;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    for (var h = 0; h < 24; h += 6) {
      final a = _angle(h * 60);
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (r + 8),
        c + Offset(math.cos(a), math.sin(a)) * (r + 14 - 2),
        Paint()
          ..color = tick
          ..strokeWidth = 2,
      );
    }
    if (bed == null || wake == null) return;
    var sweep = (wake! - bed!) / 1440 * 2 * math.pi;
    if (sweep <= 0) sweep += 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      _angle(bed!),
      sweep,
      false,
      Paint()
        ..color = arc
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_DialPainter o) => o.bed != bed || o.wake != wake;
}

// ---- Workout: the week as a board -------------------------------------------

class WorkoutSignature extends StatelessWidget {
  const WorkoutSignature({super.key, required this.logs, required this.today});
  final List<WorkoutLog> logs;
  final String today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final monday = weekStart(today);
    final days = [for (var i = 0; i < 7; i++) addDays(monday, i)];
    final inWeek = logs.where((l) => days.contains(l.localDay)).toList();
    final minutes = inWeek.fold(0, (a, l) => a + l.durationMin);
    final active = {for (final l in inWeek) l.localDay};
    return _summary(
      '${inWeek.length} sessions and $minutes minutes this week',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        DateFormat('E').format(parseDay(d)).substring(0, 1),
                        style: text.labelSmall,
                      ),
                      const SizedBox(height: Space.xs),
                      Container(
                        key: Key('week-day-$d'),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active.contains(d) ? t.primary : null,
                          border: Border.all(
                            color: d == today ? t.ink : t.hairline,
                            width: d == today ? 2 : 1,
                          ),
                        ),
                        child: active.contains(d)
                            ? Icon(
                                Icons.fitness_center,
                                size: 16,
                                color: t.onPrimary,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(
            '${inWeek.length} ${inWeek.length == 1 ? 'session' : 'sessions'} '
            'this week · $minutes min',
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}

// ---- Mood: five faces and a month of shades ---------------------------------

class MoodSignature extends StatelessWidget {
  const MoodSignature({
    super.key,
    required this.deps,
    required this.logs,
    required this.today,
  });
  final AppDeps deps;
  final List<Log> logs;
  final String today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final byDay = moodByDay(logs);
    final first = parseDay('${today.substring(0, 7)}-01');
    final count = DateTime(first.year, first.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= count; d++)
        _day(
          context,
          '${today.substring(0, 8)}${d.toString().padLeft(2, '0')}',
          d,
          byDay,
          t,
          text,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('How are you feeling?'),
        const SizedBox(height: Space.s),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 1; i <= 5; i++)
              Semantics(
                button: true,
                label: moodLabels[i - 1],
                child: InkResponse(
                  key: Key('mood-face-$i'),
                  radius: 28,
                  onTap: () => deps.repo.createMood(i),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: Center(
                      child: MoodFace(i, size: 36, color: t.primary),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        Eyebrow(DateFormat('MMMM yyyy').format(first)),
        const SizedBox(height: Space.s),
        _summary(
          'Mood calendar for ${DateFormat('MMMM').format(first)}, '
          '${byDay.keys.where((d) => d.startsWith(today.substring(0, 7))).length} days logged',
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: cells,
          ),
        ),
      ],
    );
  }

  Widget _day(
    BuildContext context,
    String day,
    int n,
    Map<String, double> byDay,
    PattyTokens t,
    TextTheme text,
  ) {
    final v = byDay[day];
    final shade = v == null
        ? null
        : Color.lerp(t.sageTint, t.primary, ((v - 1) / 4).clamp(0.0, 1.0));
    final dark = v != null && v >= 3.5;
    return Container(
      key: Key('mood-day-$day'),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: shade,
        border: Border.all(color: day == today ? t.ink : t.hairline),
      ),
      child: Text(
        '$n',
        style: text.labelSmall?.copyWith(color: dark ? t.onPrimary : t.ink2),
      ),
    );
  }
}
