import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';
import '../lock/lock_gate.dart';
import '../onboarding/onboarding_flow.dart';
import '../settings/app_settings.dart';
import '../shell/app_shell.dart';
import 'deps.dart';

class PattyApp extends StatelessWidget {
  const PattyApp({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: deps.settings,
    builder: (context, _) => MaterialApp(
      title: 'Patty',
      debugShowCheckedModeBanner: false,
      theme: pattyTheme(Brightness.light),
      darkTheme: pattyTheme(Brightness.dark),
      themeMode: switch (deps.settings.theme) {
        ThemePref.light => ThemeMode.light,
        ThemePref.dark => ThemeMode.dark,
        ThemePref.system => ThemeMode.system,
      },
      builder: (context, child) =>
          LockGate(lock: deps.lock, child: child ?? const SizedBox()),
      home: deps.settings.onboarded
          ? AppShell(deps: deps)
          : OnboardingFlow(deps: deps),
    ),
  );
}
