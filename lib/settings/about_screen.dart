import 'package:material_ui/material_ui.dart';

import '../app/version.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import 'privacy_policy.dart';

/// What Patty is and what it does not do.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Opens the policy in the browser, or says where to read it.
  static Future<void> _openPolicy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await openPrivacyPolicy()) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Read it at $privacyPolicyAddress')),
      );
  }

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
            const SizedBox(height: Space.m),
            Text(
              'Patty is not a medical device and does not diagnose, treat, '
              'cure or prevent any medical condition. For medical advice, '
              'diagnosis or treatment, ask a doctor or another qualified '
              'health professional.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: Space.l),
            PattyRow(
              title: 'Privacy policy',
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openPolicy(context),
            ),
            PattyRow(
              title: 'Open-source licences',
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  showLicensePage(context: context, applicationName: 'Patty'),
            ),
            PattyRow(title: 'Version', trailing: const Text(appVersion)),
          ],
        ),
      ),
    );
  }
}
