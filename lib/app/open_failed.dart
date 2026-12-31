import 'package:material_ui/material_ui.dart';

import '../design/theme.dart';
import '../design/tokens.dart';

/// Shown when the encrypted data cannot be opened, instead of a blank screen.
class OpenFailed extends StatelessWidget {
  const OpenFailed({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: pattyTheme(Brightness.light),
    darkTheme: pattyTheme(Brightness.dark),
    home: Builder(
      builder: (context) {
        final t = Theme.of(context).textTheme;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                const SizedBox(height: Space.xl),
                Text('Patty could not open your data', style: t.headlineMedium),
                const SizedBox(height: Space.m),
                Text(
                  'Nothing has been deleted. Restart the phone and try again.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: Space.m),
                Text(
                  'If it keeps happening and you have a backup, clear Patty’s '
                  'storage in the phone’s settings, open it again and choose '
                  '“I already have a backup”. Clearing storage deletes what '
                  'is on this phone.',
                  style: t.bodyMedium,
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
