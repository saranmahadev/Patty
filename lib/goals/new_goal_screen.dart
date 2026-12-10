import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/goals.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/range.dart';
import '../domain/units.dart';
import 'goal_format.dart';

/// Create a goal: kind, then a metric valid for it, then a target.
class NewGoalScreen extends StatefulWidget {
  const NewGoalScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<NewGoalScreen> createState() => _NewGoalScreenState();
}

class _NewGoalScreenState extends State<NewGoalScreen> {
  GoalKind _kind = GoalKind.target;
  GoalMetric _metric = GoalMetric.weight;
  String _tracker = 'mood';
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _start = TextEditingController();
  final _date = TextEditingController();

  bool get _imp => widget.deps.settings.imperial;

  @override
  void initState() {
    super.initState();
    _prefillStart();
  }

  Future<void> _prefillStart() async {
    if (_kind != GoalKind.target) return;
    final v = await _latest(_metric);
    if (!mounted) return;
    _start.text = v == null ? '' : _show(_metric, v);
  }

  /// Latest weight or waist, read from a bounded window.
  Future<double?> _latest(GoalMetric m) async {
    final repo = widget.deps.repo;
    if (m == GoalMetric.weight) {
      final l = await repo.latestOf(LogType.weight);
      return l is WeightLog ? l.kg : null;
    }
    final today = widget.deps.today;
    final logs = await repo.between(
      addDays(today, -365),
      today,
      types: {LogType.measurement},
    );
    for (final l in logs) {
      if (l is MeasurementLog && l.site == 'waist') return l.cm;
    }
    return null;
  }

  String _show(GoalMetric m, double v) => switch (m) {
    GoalMetric.weight => Units.num1(Units.kgToDisplay(v, imperial: _imp)),
    GoalMetric.waist => Units.num1(Units.cmToDisplay(v, imperial: _imp)),
    GoalMetric.water => Units.num1(Units.mlToDisplay(v, imperial: _imp)),
    _ => Units.num1(v),
  };

  double _metricValue(GoalMetric m, double typed) => switch (m) {
    GoalMetric.weight => Units.displayToKg(typed, imperial: _imp),
    GoalMetric.waist => Units.displayToCm(typed, imperial: _imp),
    GoalMetric.water => Units.displayToMl(typed, imperial: _imp),
    _ => typed,
  };

  String _fieldUnit(GoalMetric m) => switch (m) {
    GoalMetric.weight => Units.weightUnit(_imp),
    GoalMetric.waist => Units.lengthUnit(_imp),
    GoalMetric.water => Units.waterUnit(_imp),
    _ => m.unit,
  };

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final typed = _num(_target);
    if (typed == null || typed <= 0) return;
    final target = _metricValue(_metric, typed);
    final base = _kind == GoalKind.target && _num(_start) != null
        ? _metricValue(_metric, _num(_start)!)
        : null;
    final name = _name.text.trim().isEmpty
        ? _defaultName(target)
        : _name.text.trim();
    final date = _date.text.trim();
    await widget.deps.planner.createGoal(
      name: name,
      category: categoryOf(_metric, _tracker),
      kind: _kind,
      metric: _metric,
      target: target,
      baseline: base,
      startDate: widget.deps.today,
      targetDate: RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ? date : null,
    );
    if (mounted) Navigator.pop(context);
  }

  String _defaultName(double target) {
    final v = goalValue(_metric, target, imperial: _imp);
    return switch (_kind) {
      GoalKind.target => 'Reach $v',
      GoalKind.daily => '${metricLabel(_metric)} $v daily',
      GoalKind.weekly => '${metricLabel(_metric)} $v weekly',
      GoalKind.consistency => 'Log $_tracker ${target.round()} days a week',
    };
  }

  void _setKind(GoalKind k) {
    setState(() {
      _kind = k;
      _metric = metricsFor(k).first;
    });
    _prefillStart();
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _start.dispose();
    _date.dispose();
    super.dispose();
  }

  Widget _chips<T>(
    List<T> items,
    T selected,
    String Function(T) label,
    void Function(T) pick,
  ) => Wrap(
    spacing: Space.s,
    runSpacing: Space.s,
    children: [
      for (final i in items)
        QuickChip(label(i), selected: i == selected, onTap: () => pick(i)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final metrics = metricsFor(_kind);
    return Scaffold(
      appBar: AppBar(title: const Text('New goal')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.gutter),
          children: [
            const Eyebrow('Type'),
            const SizedBox(height: Space.s),
            _chips(GoalKind.values, _kind, kindLabel, _setKind),
            const SizedBox(height: Space.l),
            const Eyebrow('Measures'),
            const SizedBox(height: Space.s),
            _chips(metrics, _metric, metricLabel, (m) {
              setState(() => _metric = m);
              _prefillStart();
            }),
            if (_metric == GoalMetric.days) ...[
              const SizedBox(height: Space.l),
              const Eyebrow('Tracker'),
              const SizedBox(height: Space.s),
              _chips(
                trackerCategories,
                trackerCategories.firstWhere((c) => c.$1 == _tracker),
                (c) => c.$2,
                (c) => setState(() => _tracker = c.$1),
              ),
            ],
            const SizedBox(height: Space.l),
            TextField(
              controller: _target,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _kind == GoalKind.consistency
                    ? 'Days per week'
                    : 'Target (${_fieldUnit(_metric)})',
              ),
            ),
            if (_kind == GoalKind.target) ...[
              const SizedBox(height: Space.m),
              TextField(
                controller: _start,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Starting value (${_fieldUnit(_metric)})',
                  helperText:
                      'Filled from your latest log. Progress runs '
                      'from here to the target.',
                ),
              ),
            ],
            const SizedBox(height: Space.m),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name (optional)'),
            ),
            const SizedBox(height: Space.m),
            TextField(
              controller: _date,
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                labelText: 'Target date (optional, yyyy-mm-dd)',
              ),
            ),
            const SizedBox(height: Space.l),
            FilledButton(onPressed: _save, child: const Text('Create goal')),
          ],
        ),
      ),
    );
  }
}
