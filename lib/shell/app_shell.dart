import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../goals/habits_screen.dart';
import '../history/history_screen.dart';
import '../progress/progress_screen.dart';
import '../settings/settings_screen.dart';
import '../today/capture_sheet.dart';
import '../today/today_screen.dart';
import '../widgets/widget_routes.dart';

const _tabs = [
  ('Today', Icons.wb_sunny_outlined),
  ('Progress', Icons.show_chart),
  ('History', Icons.calendar_month_outlined),
  ('Habits', Icons.repeat),
  ('Settings', Icons.tune),
];

/// Five destinations. Screens not built yet show their name only.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.deps});
  final AppDeps deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _i = 0;
  StreamSubscription<String>? _routes;

  @override
  void initState() {
    super.initState();
    // A widget tap may have started the app, or may arrive while it is open.
    widget.deps.widgets.takeRoute().then(_route);
    _routes = widget.deps.widgets.routes.listen(_route);
  }

  @override
  void dispose() {
    _routes?.cancel();
    super.dispose();
  }

  void _route(String? route) {
    final type = WidgetRoutes.parse(route ?? '');
    if (type == null || !mounted) return;
    setState(() => _i = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) captures[type]!(context, widget.deps);
    });
  }

  Widget _page(int i) => switch (i) {
    0 => TodayScreen(deps: widget.deps),
    1 => ProgressScreen(deps: widget.deps),
    2 => HistoryScreen(deps: widget.deps),
    3 => HabitsScreen(deps: widget.deps),
    4 => SettingsScreen(deps: widget.deps),
    _ => Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        _tabs[i].$1,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    ),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: _page(_i)),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _i,
      onDestinationSelected: (i) => setState(() => _i = i),
      destinations: [
        for (final (label, icon) in _tabs)
          NavigationDestination(icon: Icon(icon), label: label),
      ],
    ),
  );
}
