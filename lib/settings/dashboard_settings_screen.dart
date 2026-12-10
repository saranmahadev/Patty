import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';

/// Which daily overview tiles Today shows. At least one stays on.
class DashboardSettingsScreen extends StatelessWidget {
  const DashboardSettingsScreen({super.key, required this.deps});
  final AppDeps deps;

  static String label(DashboardMetric m) => switch (m) {
    DashboardMetric.water => 'Water',
    DashboardMetric.calories => 'Calories',
    DashboardMetric.sleep => 'Sleep',
    DashboardMetric.activity => 'Activity',
    DashboardMetric.weight => 'Weight',
    DashboardMetric.mood => 'Mood',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dashboard')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: deps.settings,
        builder: (context, _) {
          final on = deps.settings.dashboard;
          return ListView(
            padding: const EdgeInsets.all(Space.gutter),
            children: [
              Text(
                'Choose what Today shows. At least one stays on.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: Space.m),
              for (final m in DashboardMetric.values)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label(m)),
                  value: on.contains(m),
                  onChanged: (v) {
                    final next = [
                      for (final x in DashboardMetric.values)
                        if (x == m ? v : on.contains(x)) x,
                    ];
                    deps.settings.setDashboard(next);
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}
