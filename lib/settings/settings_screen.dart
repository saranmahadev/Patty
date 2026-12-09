import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_screen.dart';
import '../backup/trash_screen.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../lock/app_lock_screen.dart';

/// The Settings tab.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.deps});
  final AppDeps deps;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final chevron = Icon(Icons.chevron_right, color: context.tokens.ink3);
    return PattyPage(
      eyebrow: 'Settings',
      title: 'Settings',
      children: [
        const Eyebrow('Privacy'),
        PattyRow(
          title: 'App lock',
          subtitle: 'PIN and fingerprint or face',
          trailing: chevron,
          onTap: () => _open(context, AppLockScreen(deps: deps)),
        ),
        const SectionTitle('Data'),
        PattyRow(
          title: 'Backup and export',
          subtitle: 'JSON, ZIP, CSV, restore and delete all',
          trailing: chevron,
          onTap: () => _open(context, BackupScreen(deps: deps)),
        ),
        PattyRow(
          title: 'Trash',
          subtitle: 'Recently deleted logs',
          trailing: chevron,
          onTap: () => _open(context, TrashScreen(deps: deps)),
        ),
      ],
    );
  }
}
