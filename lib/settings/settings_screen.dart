import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_screen.dart';
import '../backup/trash_screen.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../health/health_screens.dart';
import '../lock/app_lock_screen.dart';
import '../onboarding/onboarding_flow.dart';
import '../domain/age.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/range.dart';
import '../domain/units.dart';
import 'about_screen.dart';
import 'app_settings.dart';
import 'dashboard_settings_screen.dart';
import 'profile_screen.dart';
import 'profile_widgets.dart';
import 'reminders_screen.dart';
import 'targets_screen.dart';

/// The Settings tab: a profile card, then rows grouped by type.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.deps});
  final AppDeps deps;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? value,
    String? subtitle,
    required Widget screen,
  }) {
    final t = context.tokens;
    return PattyRow(
      title: title,
      subtitle: subtitle,
      leading: _IconTile(icon),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(value, style: Theme.of(context).textTheme.bodySmall),
          Icon(Icons.chevron_right, color: t.ink3),
        ],
      ),
      onTap: () => _open(context, screen),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: deps.settings,
    builder: (context, _) {
      final s = deps.settings;
      final remindersOn = s.reminderPlans.length;
      final hcOn = s.hcRead.isNotEmpty || s.hcWrite.isNotEmpty;
      return PattyPage(
        eyebrow: 'Settings',
        title: 'Settings',
        children: [
          _ProfileCard(
            deps: deps,
            onTap: () => _open(context, ProfileScreen(deps: deps)),
          ),
          const SectionTitle('Tracking'),
          _row(
            context,
            icon: Icons.flag_outlined,
            title: 'Targets',
            subtitle: 'Water, calories, protein, sleep, weight',
            screen: TargetsScreen(deps: deps),
          ),
          _row(
            context,
            icon: Icons.dashboard_outlined,
            title: 'Dashboard',
            value: '${s.dashboard.length} tiles',
            screen: DashboardSettingsScreen(deps: deps),
          ),
          _row(
            context,
            icon: Icons.notifications_none,
            title: 'Reminders',
            value: remindersOn == 0 ? 'Off' : '$remindersOn on',
            screen: RemindersScreen(deps: deps),
          ),
          const SectionTitle('Appearance'),
          PattyRow(
            title: 'Theme',
            leading: const _IconTile(Icons.wb_sunny_outlined),
            trailing: _Segmented<ThemePref>(
              value: s.theme,
              options: const [
                ('Auto', ThemePref.system),
                ('Light', ThemePref.light),
                ('Dark', ThemePref.dark),
              ],
              onChanged: s.setTheme,
            ),
          ),
          PattyRow(
            title: 'Imperial units',
            subtitle: 'lb, in and fl oz',
            leading: const _IconTile(Icons.straighten),
            trailing: Semantics(
              label: 'Imperial units',
              child: Switch(value: s.imperial, onChanged: s.setImperial),
            ),
            onTap: () => s.setImperial(!s.imperial),
          ),
          const SectionTitle('Privacy and security'),
          _row(
            context,
            icon: Icons.lock_outline,
            title: 'App lock',
            subtitle: 'PIN and fingerprint or face',
            screen: AppLockScreen(deps: deps),
          ),
          const SectionTitle('Data'),
          _row(
            context,
            icon: Icons.ios_share,
            title: 'Backup and export',
            subtitle: 'JSON, ZIP, CSV, restore and delete all',
            screen: BackupScreen(deps: deps),
          ),
          _row(
            context,
            icon: Icons.delete_outline,
            title: 'Trash',
            subtitle: 'Recently deleted logs',
            screen: TrashScreen(deps: deps),
          ),
          const SectionTitle('Connections'),
          _row(
            context,
            icon: Icons.favorite_border,
            title: 'Health Connect',
            value: hcOn ? 'On' : 'Off',
            subtitle: 'Share logs with other health apps',
            screen: HealthConnectScreen(deps: deps),
          ),
          const SectionTitle('Home screen'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show numbers on widgets'),
            subtitle: const Text(
              'Today\'s totals on the home screen. Off shows buttons only.',
            ),
            value: deps.settings.widgetShowValues,
            onChanged: deps.settings.setWidgetShowValues,
          ),
          const SectionTitle('Setup and about'),
          _row(
            context,
            icon: Icons.replay,
            title: 'Set up again',
            subtitle: 'Units, aim, trackers, targets and reminders',
            screen: OnboardingFlow(deps: deps, rerun: true),
          ),
          _row(
            context,
            icon: Icons.info_outline,
            title: 'About Patty',
            screen: const AboutScreen(),
          ),
        ],
      );
    },
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: context.tokens.sageTint,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 20, color: context.tokens.primary),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.deps, required this.onTap});
  final AppDeps deps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = deps.settings;
    final text = Theme.of(context).textTheme;
    final age = s.birthDate == null ? null : ageOn(s.birthDate!, deps.today);
    // The latest weigh-in in the last year (a window, never every log).
    return StreamBuilder<List<Log>>(
      stream: deps.repo.watchBetween(
        addDays(deps.today, -365),
        deps.today,
        types: {LogType.weight},
      ),
      builder: (context, snap) {
        final latest = snap.data?.whereType<WeightLog>().firstOrNull;
        final w = latest?.kg;
        final h = s.heightCm;
        final bmi = (w != null && h != null)
            ? Calc.bmi(weightKg: w, heightCm: h)
            : null;
        final imp = s.imperial;
        final facts = [
          if (age != null) ('AGE', '$age'),
          if (h != null)
            (
              'HEIGHT',
              '${Units.num1(Units.cmToDisplay(h, imperial: imp))} ${Units.lengthUnit(imp)}',
            ),
          if (w != null)
            (
              'WEIGHT',
              '${Units.num1(Units.kgToDisplay(w, imperial: imp))} ${Units.weightUnit(imp)}',
            ),
          if (bmi != null) ('BMI', Units.num1(bmi)),
        ];
        return InkWell(
          key: const Key('profile-card'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(Space.m),
            decoration: BoxDecoration(
              border: Border.all(color: t.hairline),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProfileAvatar(deps: deps, size: 56),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name.isEmpty ? 'Your profile' : s.name,
                            style: text.titleLarge,
                          ),
                          Text('Edit profile', style: text.bodySmall),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: t.ink3),
                  ],
                ),
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: Space.m),
                  Wrap(
                    spacing: Space.l,
                    runSpacing: Space.s,
                    children: [
                      for (final (k, v) in facts)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(k, style: text.labelSmall),
                            Text(v, style: text.titleMedium),
                          ],
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A compact segmented control for a few mutually exclusive choices.
class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final T value;
  final List<(String, T)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: t.sageTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (label, v) in options)
            Semantics(
              button: true,
              selected: v == value,
              label: label,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onChanged(v),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == value ? t.paper : null,
                    borderRadius: BorderRadius.circular(8),
                    border: v == value ? Border.all(color: t.hairline) : null,
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: v == value ? t.ink : t.ink2,
                        fontWeight: v == value ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
