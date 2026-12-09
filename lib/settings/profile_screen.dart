import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/units.dart';
import 'settings_widgets.dart';

/// Height and date of birth. Height feeds BMI.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.deps});
  final AppDeps deps;

  static bool validBirthDate(String s, String today) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return false;
    final d = DateTime.tryParse(s);
    if (d == null || dayKey(d) != s) return false;
    return s.compareTo(today) < 0 && d.year >= 1900;
  }

  Future<void> _height(BuildContext context) async {
    final s = deps.settings;
    final imp = s.imperial;
    final cur = s.heightCm == null
        ? null
        : Units.num1(Units.cmToDisplay(s.heightCm!, imperial: imp));
    final v = await promptNumber(
      context,
      title: 'Height',
      label: 'Height (${Units.lengthUnit(imp)})',
      initial: cur,
    );
    if (v == null) return;
    final cm = Units.displayToCm(v, imperial: imp);
    if (cm < 50 || cm > 260) return;
    await s.setHeightCm(cm);
  }

  Future<void> _birth(BuildContext context) async {
    final v = await promptText(
      context,
      title: 'Date of birth',
      label: 'yyyy-mm-dd',
      initial: deps.settings.birthDate,
    );
    if (v == null) return;
    if (v.isEmpty) {
      await deps.settings.setBirthDate(null);
    } else if (validBirthDate(v, deps.today)) {
      await deps.settings.setBirthDate(v);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile')),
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
                title: 'Height',
                subtitle: 'Used for BMI',
                trailing: Text(
                  s.heightCm == null
                      ? 'Not set'
                      : '${Units.num1(Units.cmToDisplay(s.heightCm!, imperial: imp))} '
                            '${Units.lengthUnit(imp)}',
                ),
                onTap: () => _height(context),
              ),
              PattyRow(
                title: 'Date of birth',
                trailing: Text(s.birthDate ?? 'Not set'),
                onTap: () => _birth(context),
              ),
            ],
          );
        },
      ),
    ),
  );
}
