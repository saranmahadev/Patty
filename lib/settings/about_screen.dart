import 'package:material_ui/material_ui.dart';

import '../app/version.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';

/// What Patty is and what it does not do.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.gutter),
          children: [
            const Eyebrow('Patty'),
            Text('Log. Track. Improve.', style: t.headlineMedium),
            const SizedBox(height: Space.m),
            Text(
              'Patty works fully offline. There is no account, no analytics, '
              'no ads and no network permission. Your health data stays on '
              'this device, encrypted, until you export it.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: Space.l),
            PattyRow(title: 'Version', trailing: const Text(appVersion)),
          ],
        ),
      ),
    );
  }
}
