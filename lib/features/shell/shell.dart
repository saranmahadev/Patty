import 'package:material_ui/material_ui.dart';
import '../../core/theme/tokens.dart';

const _tabs = [
  ('Today', Icons.wb_sunny_outlined),
  ('Progress', Icons.show_chart),
  ('History', Icons.calendar_month_outlined),
  ('Goals', Icons.track_changes),
  ('Settings', Icons.tune),
];

/// Five-destination shell. Screens are placeholders until their phase.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PATTY', style: t.labelSmall),
              const SizedBox(height: Space.s),
              Text(_tabs[_i].$1, style: t.headlineMedium),
            ],
          ),
        ),
      ),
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
}
