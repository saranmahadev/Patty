import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_screen.dart';
import '../backup/trash_screen.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../lock/app_lock_screen.dart';
import '../onboarding/onboarding_flow.dart';
import 'about_screen.dart';
import 'app_settings.dart';
import 'dashboard_settings_screen.dart';
import 'profile_screen.dart';
import 'reminders_screen.dart';
import 'targets_screen.dart';

/// The Settings tab.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.deps});
  final AppDeps deps;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _healthConnect(BuildContext context) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Health Connect'),
      content: const Text(
        'Importing from and exporting to Health Connect is optional and is '
        'not part of this version. It would need extra health permissions, '
        'and Patty keeps its permission list short. Everything works '
        'without it.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final chevron = Icon(Icons.chevron_right, color: context.tokens.ink3);
    return ListenableBuilder(
      listenable: deps.settings,
      builder: (context, _) {
        final s = deps.settings;
        return PattyPage(
          eyebrow: 'Settings',
          title: 'Settings',
          children: [
            const Eyebrow('Profile'),
            PattyRow(
              title: 'Profile',
              subtitle: 'Height and date of birth',
              trailing: chevron,
              onTap: () => _open(context, ProfileScreen(deps: deps)),
            ),
            const SectionTitle('Units and appearance'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Imperial units'),
              subtitle: const Text('lb, in and fl oz instead of kg, cm and ml'),
              value: s.imperial,
              onChanged: s.setImperial,
            ),
            Wrap(
              spacing: Space.s,
              children: [
                for (final (label, v) in const [
                  ('System', ThemePref.system),
                  ('Light', ThemePref.light),
                  ('Dark', ThemePref.dark),
                ])
                  QuickChip(
                    label,
                    selected: s.theme == v,
                    onTap: () => s.setTheme(v),
                  ),
              ],
            ),
            const SectionTitle('Tracking'),
            PattyRow(
              title: 'Targets',
              subtitle: 'Water, calories, protein, sleep, weight',
              trailing: chevron,
              onTap: () => _open(context, TargetsScreen(deps: deps)),
            ),
            PattyRow(
              title: 'Dashboard',
              subtitle: 'What Today shows',
              trailing: chevron,
              onTap: () => _open(context, DashboardSettingsScreen(deps: deps)),
            ),
            PattyRow(
              title: 'Reminders',
              subtitle: 'Optional, off by default',
              trailing: chevron,
              onTap: () => _open(context, RemindersScreen(deps: deps)),
            ),
            const SectionTitle('Privacy'),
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
            const SectionTitle('Integrations'),
            PattyRow(
              title: 'Health Connect',
              subtitle: 'Optional, not part of this version',
              trailing: chevron,
              onTap: () => _healthConnect(context),
            ),
            const SectionTitle('Setup'),
            PattyRow(
              title: 'Set up again',
              subtitle: 'Units, aim, trackers, targets and reminders',
              trailing: chevron,
              onTap: () =>
                  _open(context, OnboardingFlow(deps: deps, rerun: true)),
            ),
            const SectionTitle('About'),
            PattyRow(
              title: 'About Patty',
              trailing: chevron,
              onTap: () => _open(context, const AboutScreen()),
            ),
          ],
        );
      },
    );
  }
}
