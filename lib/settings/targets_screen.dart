import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/units.dart';
import 'settings_widgets.dart';

/// Daily targets and water serving sizes, shown in the user's units and
/// stored in metric.
class TargetsScreen extends StatelessWidget {
  const TargetsScreen({super.key, required this.deps});
  final AppDeps deps;

  Future<void> _water(BuildContext context) async {
    final s = deps.settings;
    final imp = s.imperial;
    final v = await promptNumber(
      context,
      title: 'Daily water',
      label: 'Water (${Units.waterUnit(imp)})',
      initial: Units.num1(
        Units.mlToDisplay(s.waterTargetMl.toDouble(), imperial: imp),
      ),
    );
    if (v != null) {
      await s.setWaterTargetMl(Units.displayToMl(v, imperial: imp).round());
    }
  }

  Future<void> _kcal(BuildContext context) async {
    final v = await promptNumber(
      context,
      title: 'Daily calories',
      label: 'Calories (kcal)',
      initial: deps.settings.kcalTarget.round().toString(),
    );
    if (v != null) await deps.settings.setKcalTarget(v);
  }

  Future<void> _protein(BuildContext context) async {
    final v = await promptNumber(
      context,
      title: 'Daily protein',
      label: 'Protein (g)',
      initial: deps.settings.proteinTarget.round().toString(),
    );
    if (v != null) await deps.settings.setProteinTarget(v);
  }

  Future<void> _sleep(BuildContext context) async {
    final v = await promptNumber(
      context,
      title: 'Sleep target',
      label: 'Hours per night',
      initial: Units.num1(deps.settings.sleepTargetMin / 60),
    );
    if (v != null && v <= 24) {
      await deps.settings.setSleepTargetMin((v * 60).round());
    }
  }

  Future<void> _weight(BuildContext context) async {
    final s = deps.settings;
    final imp = s.imperial;
    final v = await promptNumber(
      context,
      title: 'Target weight',
      label: 'Weight (${Units.weightUnit(imp)})',
      initial: s.weightTargetKg == null
          ? null
          : Units.num1(Units.kgToDisplay(s.weightTargetKg!, imperial: imp)),
    );
    if (v != null) {
      await s.setWeightTargetKg(Units.displayToKg(v, imperial: imp));
    }
  }

  Future<void> _servings(BuildContext context) async {
    final s = deps.settings;
    final imp = s.imperial;
    final v = await promptText(
      context,
      title: 'Serving sizes',
      label: 'Amounts (${Units.waterUnit(imp)}), separated by commas',
      initial: s.servingsMl
          .map(
            (e) => Units.num1(Units.mlToDisplay(e.toDouble(), imperial: imp)),
          )
          .join(', '),
    );
    if (v == null) return;
    final parts = v
        .split(RegExp(r'[,\s]+'))
        .where((e) => e.isNotEmpty)
        .map(double.tryParse)
        .toList();
    if (parts.isEmpty ||
        parts.length > 6 ||
        parts.any((e) => e == null || e <= 0)) {
      return;
    }
    await s.setServingsMl([
      for (final p in parts) Units.displayToMl(p!, imperial: imp).round(),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Targets')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: deps.settings,
        builder: (context, _) {
          final s = deps.settings;
          final imp = s.imperial;
          return ListView(
            padding: const EdgeInsets.all(Space.gutter),
            children: [
              PattyRow(
                title: 'Water',
                trailing: Text(Units.waterText(s.waterTargetMl, imperial: imp)),
                onTap: () => _water(context),
              ),
              PattyRow(
                title: 'Serving sizes',
                subtitle: 'Quick-add buttons on the Water screen',
                trailing: Text(
                  s.servingsMl
                      .map((e) => Units.waterText(e, imperial: imp))
                      .join(', '),
                ),
                onTap: () => _servings(context),
              ),
              PattyRow(
                title: 'Calories',
                trailing: Text('${s.kcalTarget.round()} kcal'),
                onTap: () => _kcal(context),
              ),
              PattyRow(
                title: 'Protein',
                trailing: Text('${s.proteinTarget.round()} g'),
                onTap: () => _protein(context),
              ),
              PattyRow(
                title: 'Sleep',
                trailing: Text(Units.duration(s.sleepTargetMin)),
                onTap: () => _sleep(context),
              ),
              PattyRow(
                title: 'Weight',
                trailing: Text(
                  s.weightTargetKg == null
                      ? 'Not set'
                      : '${Units.num1(Units.kgToDisplay(s.weightTargetKg!, imperial: imp))} '
                            '${Units.weightUnit(imp)}',
                ),
                onTap: () => _weight(context),
              ),
              const SectionTitle('Habits'),
              Text(
                'Grace days let a habit miss a day without breaking.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                children: [
                  for (var d = 0; d <= 3; d++)
                    QuickChip(
                      '$d',
                      selected: s.graceDays == d,
                      onTap: () => s.setGraceDays(d),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}
