import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/summary.dart';
import '../domain/workout_stats.dart';
import '../today/capture_sheet.dart';

/// Log a workout. Defaults to a 30-minute walk, so a walk is two taps:
/// open the sheet, Save. Repeat last and templates sit on top.
Future<void> openWorkoutSheet(BuildContext context, AppDeps deps) async {
  final last = await deps.repo.latestOf(LogType.workout) as WorkoutLog?;
  final names = await deps.library.exerciseNames();
  if (!context.mounted) return;
  await showCaptureSheet<void>(
    context,
    title: 'Log workout',
    builder: (_) => _WorkoutBody(deps: deps, last: last, exerciseNames: names),
  );
}

Future<void> editWorkout(BuildContext context, AppDeps deps, Log l) async {
  final names = await deps.library.exerciseNames();
  if (!context.mounted) return;
  await showCaptureSheet<void>(
    context,
    title: 'Edit workout',
    builder: (_) => _WorkoutBody(
      deps: deps,
      editing: l as WorkoutLog,
      exerciseNames: names,
    ),
  );
}

class _SetRow {
  _SetRow(String exercise, String reps, String weight)
    : exercise = TextEditingController(text: exercise),
      reps = TextEditingController(text: reps),
      weight = TextEditingController(text: weight);
  final TextEditingController exercise, reps, weight;
  void dispose() {
    exercise.dispose();
    reps.dispose();
    weight.dispose();
  }
}

class _WorkoutBody extends StatefulWidget {
  const _WorkoutBody({
    required this.deps,
    this.last,
    this.editing,
    required this.exerciseNames,
  });
  final AppDeps deps;
  final WorkoutLog? last, editing;
  final List<String> exerciseNames;
  @override
  State<_WorkoutBody> createState() => _WorkoutBodyState();
}

class _WorkoutBodyState extends State<_WorkoutBody> {
  late WorkoutKind _kind = widget.editing?.kind ?? WorkoutKind.walking;
  late final _duration = TextEditingController(
    text: '${widget.editing?.durationMin ?? 30}',
  );
  late final _distance = TextEditingController(
    text: widget.editing?.distanceKm == null
        ? ''
        : '${widget.editing!.distanceKm}',
  );
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  late final _note = TextEditingController(text: widget.editing?.note ?? '');
  final _templateName = TextEditingController();
  bool _saveTemplate = false;
  late final List<_SetRow> _sets = [
    for (final s in widget.editing?.sets ?? const <WorkoutSet>[])
      _SetRow(s.exercise, '${s.reps}', '${s.weightKg}'),
  ];

  @override
  void dispose() {
    for (final c in [_duration, _distance, _name, _note, _templateName]) {
      c.dispose();
    }
    for (final s in _sets) {
      s.dispose();
    }
    super.dispose();
  }

  double? _d(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  List<WorkoutSet> _parsedSets() => [
    for (final s in _sets)
      if (s.exercise.text.trim().isNotEmpty &&
          int.tryParse(s.reps.text.trim()) != null)
        WorkoutSet(
          exercise: s.exercise.text.trim(),
          reps: int.parse(s.reps.text.trim()),
          weightKg: _d(s.weight) ?? 0,
        ),
  ];

  Future<void> _save() async {
    final minutes = int.tryParse(_duration.text.trim()) ?? 0;
    final sets = isStrength(_kind) ? _parsedSets() : const <WorkoutSet>[];
    if (minutes <= 0 && sets.isEmpty) return;
    final dist = _kind.isCardio ? _d(_distance) : null;
    final r = widget.deps.repo;
    if (widget.editing != null) {
      await r.updateWorkout(
        widget.editing!.id,
        kind: _kind,
        name: _name.text,
        durationMin: minutes,
        distanceKm: dist,
        note: _note.text,
        sets: sets,
      );
    } else {
      await r.createWorkout(
        kind: _kind,
        name: _name.text,
        durationMin: minutes,
        distanceKm: dist,
        note: _note.text,
        sets: sets,
      );
    }
    if (_saveTemplate && _templateName.text.trim().isNotEmpty) {
      await widget.deps.library.saveTemplate(
        name: _templateName.text,
        kind: _kind.name,
        durationMin: minutes,
        distanceKm: dist,
        setsJson: jsonEncode([
          for (final s in sets) {'e': s.exercise, 'r': s.reps, 'w': s.weightKg},
        ]),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _repeat(WorkoutLog l) async {
    await widget.deps.repo.createWorkout(
      kind: l.kind,
      name: l.name,
      durationMin: l.durationMin,
      distanceKm: l.distanceKm,
      note: l.note,
      sets: l.sets,
    );
    if (mounted) Navigator.pop(context);
  }

  void _applyTemplate(TemplateRow t) {
    setState(() {
      _kind = WorkoutKind.values.firstWhere(
        (k) => k.name == t.kind,
        orElse: () => WorkoutKind.other,
      );
      _duration.text = '${t.durationMin}';
      _distance.text = t.distanceKm == null ? '' : '${t.distanceKm}';
      for (final s in _sets) {
        s.dispose();
      }
      _sets.clear();
      for (final j in jsonDecode(t.setsJson) as List) {
        _sets.add(_SetRow('${j['e']}', '${j['r']}', '${j['w']}'));
      }
    });
  }

  Widget _setRow(int i) {
    final s = _sets[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 3,
            child: Autocomplete<String>(
              initialValue: TextEditingValue(text: s.exercise.text),
              optionsBuilder: (v) => v.text.isEmpty
                  ? const []
                  : widget.exerciseNames
                        .where(
                          (n) => n.toLowerCase().contains(v.text.toLowerCase()),
                        )
                        .take(6),
              onSelected: (v) => s.exercise.text = v,
              fieldViewBuilder: (context, c, f, _) {
                c.addListener(() => s.exercise.text = c.text);
                return TextField(
                  controller: c,
                  focusNode: f,
                  decoration: const InputDecoration(labelText: 'Exercise'),
                );
              },
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: TextField(
              controller: s.reps,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Reps'),
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: TextField(
              controller: s.weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'kg'),
            ),
          ),
          IconButton(
            tooltip: 'Remove set',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => _sets.removeAt(i).dispose()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pace =
        _kind.isCardio &&
            _d(_distance) != null &&
            (int.tryParse(_duration.text) ?? 0) > 0
        ? Calc.paceMinPerKm(
            int.parse(_duration.text).toDouble(),
            _d(_distance)!,
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.editing == null)
          StreamBuilder<List<TemplateRow>>(
            stream: widget.deps.library.watchTemplates(),
            builder: (context, snap) {
              final templates = snap.data ?? const <TemplateRow>[];
              final last = widget.last;
              if (last == null && templates.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (last != null) ...[
                        QuickChip(
                          'Repeat: ${describeLog(last).title} ${last.durationMin} min',
                          onTap: () => _repeat(last),
                        ),
                        const SizedBox(width: Space.s),
                      ],
                      for (final tpl in templates) ...[
                        QuickChip(tpl.name, onTap: () => _applyTemplate(tpl)),
                        const SizedBox(width: Space.s),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final k in WorkoutKind.values)
              QuickChip(
                workoutLabel(k).replaceAll(' training', ''),
                selected: _kind == k,
                onTap: () => setState(() => _kind = k),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        if (_kind == WorkoutKind.other)
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Activity name'),
          ),
        if (isStrength(_kind)) ...[
          const Eyebrow('Sets'),
          const SizedBox(height: Space.s),
          for (var i = 0; i < _sets.length; i++) _setRow(i),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add set'),
            onPressed: () => setState(() {
              final p = _sets.isEmpty ? null : _sets.last;
              _sets.add(
                _SetRow(
                  p?.exercise.text ?? '',
                  p?.reps.text ?? '',
                  p?.weight.text ?? '',
                ),
              );
            }),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _duration,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: isStrength(_kind)
                      ? 'Duration (min, optional)'
                      : 'Duration (min)',
                ),
              ),
            ),
            if (_kind.isCardio) ...[
              const SizedBox(width: Space.m),
              Expanded(
                child: TextField(
                  controller: _distance,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Distance (km, optional)',
                  ),
                ),
              ),
            ],
          ],
        ),
        if (!isStrength(_kind))
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Wrap(
              spacing: Space.s,
              children: [
                for (final m in const [15, 30, 45, 60])
                  QuickChip(
                    '$m min',
                    selected: _duration.text == '$m',
                    onTap: () => setState(() => _duration.text = '$m'),
                  ),
              ],
            ),
          ),
        if (pace != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text('Pace ${paceText(pace)}', style: t.titleMedium),
          ),
        const SizedBox(height: Space.s),
        TextField(
          controller: _note,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        if (widget.editing == null) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Save as template'),
            value: _saveTemplate,
            onChanged: (v) => setState(() => _saveTemplate = v),
          ),
          if (_saveTemplate)
            TextField(
              controller: _templateName,
              decoration: const InputDecoration(labelText: 'Template name'),
            ),
        ],
        const SizedBox(height: Space.m),
        FilledButton(
          onPressed: _save,
          child: Text(widget.editing == null ? 'Save' : 'Update'),
        ),
      ],
    );
  }
}
