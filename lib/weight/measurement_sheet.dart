import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import '../domain/units.dart';
import '../today/capture_sheet.dart';

Future<void> openMeasurementSheet(BuildContext context, AppDeps deps) =>
    showCaptureSheet<void>(
      context,
      title: 'Log measurement',
      builder: (_) => _MeasureBody(deps: deps),
    );

Future<void> editMeasurement(BuildContext context, AppDeps deps, Log l) =>
    showCaptureSheet<void>(
      context,
      title: 'Edit measurement',
      builder: (_) => _MeasureBody(deps: deps, editing: l as MeasurementLog),
    );

class _MeasureBody extends StatefulWidget {
  const _MeasureBody({required this.deps, this.editing});
  final AppDeps deps;
  final MeasurementLog? editing;
  @override
  State<_MeasureBody> createState() => _MeasureBodyState();
}

class _MeasureBodyState extends State<_MeasureBody> {
  late final bool _imp = widget.deps.settings.imperial;
  late String _site = widget.editing?.site ?? 'waist';
  late final _v = TextEditingController(
    text: widget.editing == null
        ? ''
        : Units.num1(Units.cmToDisplay(widget.editing!.cm, imperial: _imp)),
  );

  @override
  void dispose() {
    _v.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = double.tryParse(_v.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0) return;
    final cm = Units.displayToCm(v, imperial: _imp);
    if (widget.editing != null) {
      // Editing a measurement replaces it: delete the old, log the new at its time.
      await widget.deps.repo.softDelete(widget.editing!.id);
      await widget.deps.repo.createMeasurement(
        _site,
        cm,
        at: widget.editing!.createdAt,
      );
    } else {
      await widget.deps.repo.createMeasurement(_site, cm);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final s in measurementSites)
            QuickChip(
              siteLabel(s),
              selected: _site == s,
              onTap: () => setState(() => _site = s),
            ),
        ],
      ),
      const SizedBox(height: Space.m),
      TextField(
        controller: _v,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: '${siteLabel(_site)} (${Units.lengthUnit(_imp)})',
        ),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: Space.m),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
