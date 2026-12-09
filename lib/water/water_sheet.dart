import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/units.dart';
import '../today/capture_sheet.dart';

/// One tap on a serving logs it. Custom opens a number field.
Future<void> openWaterSheet(BuildContext context, AppDeps deps) =>
    showCaptureSheet<void>(
      context,
      title: 'Add water',
      builder: (sheet) => _WaterBody(deps: deps),
    );

Future<void> editWater(BuildContext context, AppDeps deps, Log l) =>
    showCaptureSheet<void>(
      context,
      title: 'Edit water',
      builder: (sheet) => _WaterBody(deps: deps, editing: l as WaterLog),
    );

class _WaterBody extends StatefulWidget {
  const _WaterBody({required this.deps, this.editing});
  final AppDeps deps;
  final WaterLog? editing;

  @override
  State<_WaterBody> createState() => _WaterBodyState();
}

class _WaterBodyState extends State<_WaterBody> {
  late final _custom = TextEditingController(
    text: widget.editing == null
        ? ''
        : Units.num1(
            Units.mlToDisplay(
              widget.editing!.ml.toDouble(),
              imperial: widget.deps.settings.imperial,
            ),
          ),
  );

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _save(int ml) async {
    if (widget.editing != null) {
      await widget.deps.repo.updateWater(widget.editing!.id, ml);
    } else {
      await widget.deps.repo.createWater(ml);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.deps.settings;
    final imp = st.imperial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.editing == null)
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final ml in st.servingsMl)
                QuickChip(
                  Units.waterText(ml, imperial: imp),
                  onTap: () => _save(ml),
                ),
            ],
          ),
        const SizedBox(height: Space.m),
        TextField(
          controller: _custom,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Custom amount (${Units.waterUnit(imp)})',
          ),
        ),
        const SizedBox(height: Space.m),
        FilledButton(
          onPressed: () {
            final v = double.tryParse(_custom.text.replaceAll(',', '.'));
            if (v == null || v <= 0) return;
            _save(Units.displayToMl(v, imperial: imp).round());
          },
          child: Text(widget.editing == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
