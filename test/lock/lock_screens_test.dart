import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton, SwitchListTile;

import '../support/app_harness.dart';

Future<void> _pin(WidgetTester t, String digits) async {
  for (final d in digits.split('')) {
    await t.tap(find.bySemanticsLabel(d));
    await t.pump();
  }
}

Future<void> _openLock(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(find.text('Settings'));
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(find.text('App lock'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> _submit(WidgetTester t, h, String label) async {
  await t.tap(find.widgetWithText(FilledButton, label));
  await t.pump();
  await h.run(t, () async {});
  await h.run(t, () async {});
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('LOCK-1 the PIN pad needs 4 digits before it continues', (
    t,
  ) async {
    final h = AppHarness();
    await _openLock(h, t);
    await t.tap(find.text('Turn on app lock'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await _pin(t, '123');
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed,
      isNull,
    );
    await _pin(t, '4');
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed,
      isNotNull,
    );
    await h.close(t);
  });

  testWidgets('LOCK-1 setting a PIN asks twice and turns the lock on', (
    t,
  ) async {
    final h = AppHarness();
    await _openLock(h, t);
    await t.tap(find.text('Turn on app lock'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await _pin(t, '4821');
    await _submit(t, h, 'Continue');
    // A mismatch is refused.
    await _pin(t, '1111');
    await _submit(t, h, 'Save');
    expect(find.text('The PINs do not match.'), findsOneWidget);
    await _pin(t, '4821');
    await _submit(t, h, 'Save');
    expect(h.deps.lock.enabled, isTrue);
    expect(find.text('App lock is on.'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('LOCK-5 and LOCK-9 locked shows only the PIN pad', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(250);
      await h.deps.lock.setPin('4821');
    });
    await h.pump(t);
    h.deps.lock.lock();
    await t.pump();
    expect(find.text('Enter your PIN'), findsOneWidget);
    // Today's content is hidden from semantics and touch.
    expect(find.bySemanticsLabel('Quick logging'), findsNothing);
    await _pin(t, '0000');
    await _submit(t, h, 'Unlock');
    expect(find.text('That PIN is not right.'), findsOneWidget);
    expect(h.deps.lock.locked, isTrue);
    await _pin(t, '4821');
    await _submit(t, h, 'Unlock');
    expect(h.deps.lock.locked, isFalse);
    expect(find.text('Enter your PIN'), findsNothing);
    await h.close(t);
  });

  testWidgets('LOCK-4 repeated wrong PINs show the wait', (t) async {
    final h = AppHarness();
    await h.run(t, () async => h.deps.lock.setPin('4821'));
    await h.pump(t);
    h.deps.lock.lock();
    await t.pump();
    for (var i = 0; i < 5; i++) {
      await _pin(t, '0000');
      await _submit(t, h, 'Unlock');
    }
    expect(find.textContaining('Wait 30 seconds'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('LOCK-6 the gate locks after the app is hidden past the delay', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.lock.setPin('4821');
      await h.deps.lock.setDelay(0);
    });
    await h.pump(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(h.deps.lock.locked, isTrue);
    expect(find.text('Enter your PIN'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('LOCK-7 biometrics report when the device cannot do them', (
    t,
  ) async {
    final h = AppHarness();
    h.bio.has = false;
    await h.run(t, () async => h.deps.lock.setPin('4821'));
    await _openLock(h, t);
    await t.tap(find.widgetWithText(SwitchListTile, 'Fingerprint or face'));
    await h.run(t, () async {});
    expect(find.textContaining('not set up'), findsOneWidget);
    expect(h.deps.lock.biometricsEnabled, isFalse);
    await h.close(t);
  });

  testWidgets('LOCK-8 turning the lock off needs the current PIN', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.lock.setPin('4821');
    });
    await _openLock(h, t);
    await t.tap(find.text('Turn off app lock'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await _pin(t, '0000');
    await _submit(t, h, 'Continue');
    expect(find.text('That PIN is not right.'), findsOneWidget);
    expect(h.deps.lock.enabled, isTrue);
    await _pin(t, '4821');
    await _submit(t, h, 'Continue');
    expect(h.deps.lock.enabled, isFalse);
    expect(find.text('App lock is off.'), findsOneWidget);
    await h.close(t);
  });
}
