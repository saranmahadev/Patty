import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import 'lock_service.dart';
import 'pin_pad.dart';

/// Covers the app with the lock screen while locked, and locks again after
/// the app has been in the background longer than the chosen delay.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.lock, required this.child});
  final LockService lock;
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.lock.backgrounded();
    } else if (state == AppLifecycleState.resumed) {
      widget.lock.resumed();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.lock,
    builder: (context, _) => Stack(
      children: [
        // The app stays mounted underneath so its state survives a lock, but
        // it is hidden from touch and from screen readers while locked.
        ExcludeSemantics(
          excluding: widget.lock.locked,
          child: IgnorePointer(
            ignoring: widget.lock.locked,
            child: widget.child,
          ),
        ),
        if (widget.lock.locked) LockScreen(lock: widget.lock),
      ],
    ),
  );
}

/// Shows no health data: only the PIN pad.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.lock});
  final LockService lock;
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.lock.biometricsEnabled) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.lock.unlockWithBiometrics(),
      );
    }
  }

  Future<String?> _try(String pin) async {
    final r = await widget.lock.unlock(pin);
    if (r.ok) return null;
    return r.waitSeconds > 0
        ? 'Too many tries. Wait ${r.waitSeconds} seconds.'
        : 'That PIN is not right.';
  }

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final t = Theme.of(context).textTheme;
    return Material(
      color: x.ground,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(Space.gutter),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Patty', style: t.headlineMedium),
                  const SizedBox(height: Space.xs),
                  Text('Enter your PIN', style: t.bodyMedium),
                  const SizedBox(height: Space.l),
                  PinPad(
                    onSubmit: _try,
                    submitLabel: 'Unlock',
                    extra: widget.lock.biometricsEnabled
                        ? Semantics(
                            button: true,
                            label: 'Unlock with fingerprint or face',
                            child: IconButton(
                              icon: const Icon(Icons.fingerprint),
                              onPressed: widget.lock.unlockWithBiometrics,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
