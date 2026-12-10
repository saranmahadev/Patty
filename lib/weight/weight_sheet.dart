import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/units.dart';
import '../photos/photo_widgets.dart';
import '../today/capture_sheet.dart';

/// Weigh-in straight from Today: the field is prefilled with the last
/// weight, so a typical entry is one edit and one tap.
Future<void> openWeightSheet(BuildContext context, AppDeps deps) async {
  final last = await deps.repo.latestOf(LogType.weight) as WeightLog?;
  if (!context.mounted) return;
  await showCaptureSheet<void>(
    context,
    title: 'Log weight',
    builder: (_) => _WeightBody(deps: deps, prefill: last?.kg),
  );
}

Future<void> editWeight(BuildContext context, AppDeps deps, Log l) =>
    showCaptureSheet<void>(
      context,
      title: 'Edit weight',
      builder: (_) => _WeightBody(deps: deps, editing: l as WeightLog),
    );

class _WeightBody extends StatefulWidget {
  const _WeightBody({required this.deps, this.prefill, this.editing});
  final AppDeps deps;
  final double? prefill;
  final WeightLog? editing;
  @override
  State<_WeightBody> createState() => _WeightBodyState();
}

class _WeightBodyState extends State<_WeightBody> {
  late final bool _imp = widget.deps.settings.imperial;
  late final _kg = TextEditingController(
    text: (widget.editing?.kg ?? widget.prefill) == null
        ? ''
        : Units.num1(
            Units.kgToDisplay(
              (widget.editing?.kg ?? widget.prefill)!,
              imperial: _imp,
            ),
          ),
  );
  late final _fat = TextEditingController(
    text: widget.editing?.bodyFatPct == null
        ? ''
        : Units.num1(widget.editing!.bodyFatPct!),
  );
  late final _note = TextEditingController(text: widget.editing?.note ?? '');
  final _photos = PhotoController();

  @override
  void dispose() {
    _kg.dispose();
    _fat.dispose();
    _note.dispose();
    _photos.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final v = _num(_kg);
    if (v == null || v <= 0) return;
    final kg = Units.displayToKg(v, imperial: _imp);
    final fat = _num(_fat);
    final r = widget.deps.repo;
    if (widget.editing != null) {
      await r.updateWeight(
        widget.editing!.id,
        kg,
        bodyFatPct: fat,
        note: _note.text,
      );
    } else {
      final id = await r.createWeight(kg, bodyFatPct: fat, note: _note.text);
      await _photos.attachTo(widget.deps.photos, id);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: _kg,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: Theme.of(context).textTheme.displayMedium,
        decoration: InputDecoration(
          labelText: 'Weight (${Units.weightUnit(_imp)})',
        ),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: Space.m),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _fat,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Body fat % (optional)',
              ),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.m),
      PhotoField(
        deps: widget.deps,
        controller: _photos,
        logId: widget.editing?.id,
      ),
      const SizedBox(height: Space.m),
      FilledButton(
        onPressed: _save,
        child: Text(widget.editing == null ? 'Save' : 'Update'),
      ),
    ],
  );
}
