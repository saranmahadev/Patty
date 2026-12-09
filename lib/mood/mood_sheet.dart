import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import '../today/capture_sheet.dart';
import 'mood_face.dart';

/// Tap a face to log it. Open "Add details" first for energy, stress, note.
Future<void> openMoodSheet(BuildContext context, AppDeps deps) =>
    showCaptureSheet<void>(
      context,
      title: 'How are you?',
      builder: (_) => _MoodBody(deps: deps),
    );

Future<void> editMood(BuildContext context, AppDeps deps, Log l) =>
    showCaptureSheet<void>(
      context,
      title: 'Edit mood',
      builder: (_) => _MoodBody(deps: deps, editing: l as MoodLog),
    );

class _MoodBody extends StatefulWidget {
  const _MoodBody({required this.deps, this.editing});
  final AppDeps deps;
  final MoodLog? editing;
  @override
  State<_MoodBody> createState() => _MoodBodyState();
}

class _MoodBodyState extends State<_MoodBody> {
  late bool _details = widget.editing != null;
  late int? _level = widget.editing?.level;
  late int? _energy = widget.editing?.energy;
  late int? _stress = widget.editing?.stress;
  late final _note = TextEditingController(text: widget.editing?.note ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final r = widget.deps.repo;
    final level = _level;
    if (level == null) return;
    if (widget.editing != null) {
      await r.updateMood(
        widget.editing!.id,
        level,
        energy: _energy,
        stress: _stress,
        note: _note.text,
      );
    } else {
      await r.createMood(
        level,
        energy: _energy,
        stress: _stress,
        note: _note.text,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _scale(String label, int? value, void Function(int?) set) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (var i = 1; i <= 5; i++) ...[
              QuickChip(
                '$i',
                selected: value == i,
                onTap: () => set(value == i ? null : i),
              ),
              const SizedBox(width: Space.s),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 1; i <= 5; i++)
              Semantics(
                button: true,
                selected: _level == i,
                label: moodLabels[i - 1],
                excludeSemantics: true,
                onTap: () {},
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() => _level = i);
                    if (!_details) _save();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(Space.xs),
                    child: Column(
                      children: [
                        MoodFace(
                          i,
                          size: 48,
                          color: _level == i ? x.primary : x.ink3,
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          moodLabels[i - 1],
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        if (!_details)
          TextButton(
            onPressed: () => setState(() => _details = true),
            child: const Text('Add details'),
          )
        else ...[
          _scale('Energy', _energy, (v) => setState(() => _energy = v)),
          const SizedBox(height: Space.m),
          _scale('Stress', _stress, (v) => setState(() => _stress = v)),
          const SizedBox(height: Space.m),
          TextField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Short note'),
          ),
          const SizedBox(height: Space.m),
          FilledButton(
            onPressed: _level == null ? null : _save,
            child: Text(widget.editing == null ? 'Save' : 'Update'),
          ),
        ],
      ],
    );
  }
}
