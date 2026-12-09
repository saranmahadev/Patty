import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import 'lock_service.dart';
import 'pin_pad.dart';

/// A full-screen PIN prompt that returns the PIN entered.
class PinPrompt extends StatelessWidget {
  const PinPrompt({
    super.key,
    required this.title,
    required this.subtitle,
    this.validate,
    this.label = 'Continue',
  });
  final String title, subtitle, label;

  /// Returns an error to show, or null to accept.
  final Future<String?> Function(String pin)? validate;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(Space.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: Space.l),
                PinPad(
                  submitLabel: label,
                  onSubmit: (pin) async {
                    final err = await validate?.call(pin);
                    if (err == null && context.mounted) {
                      Navigator.pop(context, pin);
                    }
                    return err;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Turn the lock on or off, change the PIN, biometrics, and the delay.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String? _message;
  LockService get lock => widget.deps.lock;

  Future<String?> _prompt(
    String title,
    String subtitle, {
    Future<String?> Function(String)? validate,
    String label = 'Continue',
  }) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => PinPrompt(
        title: title,
        subtitle: subtitle,
        validate: validate,
        label: label,
      ),
    ),
  );

  /// Asks for the current PIN and checks it with [LockService].
  Future<String?> _current(String title) => _prompt(
    title,
    'Enter your current PIN.',
    // unlock() both checks the PIN and applies the wait after failures.
    validate: (pin) async {
      final r = await lock.unlock(pin);
      return r.ok ? null : _wrong(r);
    },
  );

  String _wrong(UnlockResult r) => r.waitSeconds > 0
      ? 'Too many tries. Wait ${r.waitSeconds} seconds.'
      : 'That PIN is not right.';

  Future<String?> _newPin() async {
    final first = await _prompt('New PIN', 'Choose 4 to 8 digits.');
    if (first == null || !mounted) return null;
    return _prompt(
      'Confirm PIN',
      'Enter the same PIN again.',
      label: 'Save',
      validate: (p) async => p == first ? null : 'The PINs do not match.',
    );
  }

  Future<void> _turnOn() async {
    final pin = await _newPin();
    if (pin == null) return;
    await lock.setPin(pin);
    if (mounted) setState(() => _message = 'App lock is on.');
  }

  Future<void> _turnOff() async {
    final pin = await _current('Turn off app lock');
    if (pin == null) return;
    await lock.disable(pin);
    if (mounted) setState(() => _message = 'App lock is off.');
  }

  Future<void> _change() async {
    final cur = await _current('Change PIN');
    if (cur == null || !mounted) return;
    final next = await _newPin();
    if (next == null) return;
    final ok = await lock.changePin(cur, next);
    if (mounted) {
      setState(() => _message = ok ? 'PIN changed.' : 'PIN not changed.');
    }
  }

  Future<void> _biometrics(bool on) async {
    if (!on) {
      await lock.disableBiometrics();
      return;
    }
    final ok = await lock.enableBiometrics();
    if (!ok && mounted) {
      setState(
        () => _message =
            'Fingerprint or face unlock is not set up on this device.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('App lock')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: lock,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(Space.gutter),
            children: [
              Text(
                'Ask for a PIN when Patty opens. The PIN stays on this '
                'device and cannot be recovered: if you forget it you will '
                'need to restore a backup or clear the app data.',
                style: t.bodyMedium,
              ),
              const SizedBox(height: Space.l),
              if (!lock.enabled)
                PattyRow(
                  title: 'Turn on app lock',
                  subtitle: 'Off by default',
                  onTap: _turnOn,
                )
              else ...[
                PattyRow(title: 'Change PIN', onTap: _change),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fingerprint or face'),
                  value: lock.biometricsEnabled,
                  onChanged: _biometrics,
                ),
                const SectionTitle('Lock after leaving the app'),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    for (final (label, s) in const [
                      ('Immediately', 0),
                      ('30 seconds', 30),
                      ('1 minute', 60),
                      ('5 minutes', 300),
                    ])
                      QuickChip(
                        label,
                        selected: lock.delaySeconds == s,
                        onTap: () => lock.setDelay(s),
                      ),
                  ],
                ),
                const SizedBox(height: Space.l),
                PattyRow(title: 'Turn off app lock', onTap: _turnOff),
              ],
              if (_message != null) ...[
                const SizedBox(height: Space.l),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _message!,
                    style: t.bodyLarge?.copyWith(color: context.tokens.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
