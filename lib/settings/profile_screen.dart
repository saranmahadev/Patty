import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/age.dart';
import '../domain/units.dart';
import 'profile_widgets.dart';
import 'settings_widgets.dart';

/// Edit profile: photo, first name, date of birth and height. Height feeds
/// BMI and the date of birth shows the age on the profile card.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.deps});
  final AppDeps deps;

  Future<void> _photo(BuildContext context) async {
    final s = deps.settings;
    final edit = await chooseAvatar(
      context,
      picker: deps.picker,
      hasPhoto: s.hasAvatar,
    );
    if (edit == null) return;
    try {
      if (edit.remove) {
        await deps.photos.removeAvatar();
        await s.setAvatarVersion(0);
      } else {
        await deps.photos.setAvatar(edit.bytes!);
        await s.setAvatarVersion(s.avatarVersion + 1);
      }
    } on FormatException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That file is not a photo.')),
        );
      }
    }
  }

  Future<void> _name(BuildContext context) async {
    final v = await promptText(
      context,
      title: 'First name',
      label: 'First name',
      initial: deps.settings.name,
    );
    if (v == null || cleanName(v).isEmpty) return;
    await deps.settings.setName(v);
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
    final v = await pickBirthDate(
      context,
      initial: deps.settings.birthDate,
      today: deps.today,
    );
    if (v != null) await deps.settings.setBirthDate(v);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit profile')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: deps.settings,
        builder: (context, _) {
          final s = deps.settings;
          final imp = s.imperial;
          return ListView(
            padding: const EdgeInsets.all(Space.gutter),
            children: [
              Center(
                child: GestureDetector(
                  onTap: () => _photo(context),
                  child: ProfileAvatar(deps: deps, size: 96),
                ),
              ),
              PattyRow(
                title: 'Change photo',
                subtitle: s.hasAvatar ? 'Photo set' : 'Optional',
                trailing: const Icon(Icons.photo_camera_outlined),
                onTap: () => _photo(context),
              ),
              PattyRow(
                title: 'Name',
                trailing: Text(s.name.isEmpty ? 'Not set' : s.name),
                onTap: () => _name(context),
              ),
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
                trailing: Text(
                  s.birthDate == null
                      ? 'Not set'
                      : '${s.birthDate} (age ${ageOn(s.birthDate!, deps.today) ?? '-'})',
                ),
                onTap: () => _birth(context),
              ),
            ],
          );
        },
      ),
    ),
  );
}
