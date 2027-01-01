import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/app/licences.dart';
import 'package:patty/app/open_failed.dart';
import 'package:patty/data/key_store.dart';
import 'package:patty/settings/about_screen.dart';
import 'package:patty/settings/reminders_screen.dart';

import '../support/app_harness.dart';

void main() {
  const channel = MethodChannel('patty/links');

  void browser({required bool there, List<String>? calls}) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls?.add(call.method);
      return there;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  testWidgets('STORE-2 About opens the policy in the browser', (t) async {
    final calls = <String>[];
    browser(there: true, calls: calls);
    final h = AppHarness();
    await h.pumpScreen(t, const AboutScreen());
    await t.tap(find.text('Privacy policy'));
    await t.pump();
    expect(calls, ['openPrivacyPolicy']);
    expect(find.textContaining('patty.saranmahadev.in'), findsNothing);
    await h.close(t);
  });

  testWidgets('STORE-2 without a browser the address is shown', (t) async {
    browser(there: false);
    final h = AppHarness();
    await h.pumpScreen(t, const AboutScreen());
    await t.tap(find.text('Privacy policy'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Read it at patty.saranmahadev.in/privacy.html'),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('STORE-5 STORE-6 licences and the health note', (t) async {
    final h = AppHarness();
    await h.pumpScreen(t, const AboutScreen());
    expect(find.textContaining('not a medical device'), findsOneWidget);
    await t.tap(find.text('Open-source licences'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(LicensePage), findsOneWidget);
    await h.close(t);
  });

  test('STORE-6 the site and the listing carry the health note', () {
    for (final path in [
      'site/index.html',
      'site/privacy.html',
      'docs/store/listing.md',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('not a medical device'),
        reason: path,
      );
    }
  });

  test('STORE-5 the typefaces have their licence', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerAppLicences();
    final all = await LicenseRegistry.licenses.toList();
    final fonts = all.firstWhere((l) => l.packages.contains('Manrope'));
    expect(
      fonts.paragraphs.map((p) => p.text).join(' '),
      contains('SIL Open Font License'),
    );
  });

  testWidgets('STORE-7 data that cannot be opened is reported', (t) async {
    await t.pumpWidget(const OpenFailed());
    expect(find.text('Patty could not open your data'), findsOneWidget);
    expect(find.textContaining('Nothing has been deleted'), findsOneWidget);
  });

  test('STORE-7 a damaged key is never replaced', () async {
    final store = MemoryKeyStore();
    await store.write('damaged');
    await expectLater(store.getOrCreateKey(), throwsStateError);
    expect(await store.read(), 'damaged');
  });

  testWidgets('STORE-8 the battery status follows the phone’s settings', (
    t,
  ) async {
    final h = AppHarness();
    h.battery.grantsOnRequest = false;
    await h.pumpScreen(t, RemindersScreen(deps: h.deps));
    await h.run(t, () async {});
    await t.tap(find.text('Open settings'));
    await h.run(t, () async {});
    expect(find.textContaining('Not allowed yet'), findsOneWidget);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    h.battery.exempt = true;
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await h.run(t, () async {});
    expect(find.textContaining('Not allowed yet'), findsNothing);
    await h.close(t);
  });
}
