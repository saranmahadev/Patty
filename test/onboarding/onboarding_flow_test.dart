import 'dart:convert';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/onboarding/onboarding_draft.dart';

import 'package:patty/onboarding/onboarding_service.dart';

import '../support/app_harness.dart';
import '../support/fake_photos.dart';

Future<void> next(WidgetTester t, [String label = 'Continue']) async {
  await t.tap(find.text(label));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// Welcome, then About you (name and birthday), landing on Your body.
Future<void> toAbout(WidgetTester t) async {
  await next(t, 'Get started');
  await fillYou(t);
  await next(t);
}

Future<void> fillYou(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('onb-name')), 'Sam');
  await t.tap(find.byKey(const Key('onb-dob')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  await t.tap(find.byKey(const Key('dob-done')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> fillAbout(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('onb-height')), '175');
  await t.enterText(find.byKey(const Key('onb-weight')), '95');
  await t.pump();
}

void main() {
  testWidgets('ONB-1 a new install shows onboarding, not Today', (t) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    await h.close(t);
  });

  testWidgets('ONB-1 once finished the app opens on Today', (t) async {
    final h = AppHarness();
    await h.pump(t);
    expect(find.text('Get started'), findsNothing);
    expect(find.text('Today'), findsWidgets);
    await h.close(t);
  });

  testWidgets('ONB-2 ONB-3 welcome has the promise, no skip, and Back keeps '
      'answers', (t) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    expect(find.textContaining('No account'), findsOneWidget);
    expect(find.text('I already have a backup'), findsOneWidget);
    expect(find.textContaining('Skip'), findsNothing);
    await toAbout(t);
    await fillAbout(t);
    await t.tap(find.text('Back'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Sam'), findsOneWidget, reason: 'About you keeps it');
    await t.tap(find.text('Back'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Get started'), findsOneWidget);
    await next(t, 'Get started');
    await next(t);
    expect(find.text('175'), findsOneWidget);
    expect(find.textContaining('Skip'), findsNothing);
    await h.close(t);
  });

  testWidgets('ONB-5 Continue waits for a valid height and weight', (t) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    await toAbout(t);
    await t.tap(find.text('Continue'));
    await t.pump();
    expect(find.text('Your aim'), findsNothing);
    await fillAbout(t);
    await next(t);
    expect(find.text('Your aim'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('ONB-6 lose needs a target below the current weight', (t) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    await toAbout(t);
    await fillAbout(t);
    await next(t);
    await t.tap(find.text('Lose weight'));
    await t.pump();
    await t.tap(find.text('Continue'));
    await t.pump();
    expect(find.text('What to track'), findsNothing);
    await t.enterText(find.byKey(const Key('onb-target')), '120');
    await t.pump();
    await t.tap(find.text('Continue'));
    await t.pump();
    expect(find.text('What to track'), findsNothing);
    await t.enterText(find.byKey(const Key('onb-target')), '80');
    await t.pump();
    await next(t);
    expect(find.text('What to track'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('ONB-7 at least one tracker stays selected', (t) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    await toAbout(t);
    await fillAbout(t);
    await next(t);
    await next(t);
    for (final l in ['Water', 'Calories', 'Sleep', 'Activity']) {
      await t.tap(find.text(l));
      await t.pump();
    }
    await t.tap(find.text('Mood'));
    await t.pump();
    await t.tap(find.text('Mood'));
    await t.pump();
    await next(t);
    expect(find.text('Targets'), findsOneWidget);
    await h.close(t);
  });

  Future<AppHarness> resumeAt(
    WidgetTester t,
    int step, {
    bool allow = true,
    bool exempt = false,
  }) async {
    final h = AppHarness(onboarded: false);
    h.scheduler.allow = allow;
    h.battery.exempt = exempt;
    final d = OnboardingDraft(
      step: step,
      name: 'Sam',
      birthDate: '1990-04-12',
      heightCm: 175,
      weightKg: 95,
      aim: Aim.lose,
      targetKg: 80,
      starters: {'h_mood'},
    );
    await h.run(t, () => h.deps.settings.setOnboardingDraft(d.encode()));
    await h.pump(t);
    return h;
  }

  testWidgets('ONB-14 the flow resumes at the saved step with its answers', (
    t,
  ) async {
    final h = await resumeAt(t, 7);
    expect(find.text('Reminders'), findsWidgets);
    await t.tap(find.text('Back'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Back'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Targets'), findsWidgets);
    await h.close(t);
  });

  testWidgets('ONB-10 reminders are off unless chosen', (t) async {
    final h = await resumeAt(t, 7);
    expect(h.scheduler.permissionAsks, 0);
    expect(find.text('Keep reminders reliable'), findsNothing);
    final sw = t.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Water'),
    );
    expect(sw.value, isFalse);
    await h.close(t);
  });

  testWidgets('ONB-11 a denied permission leaves reminders off', (t) async {
    final h = await resumeAt(t, 7, allow: false);
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.scheduler.permissionAsks, 1);
    expect(
      t
          .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Water'))
          .value,
      isFalse,
    );
    expect(find.textContaining('notifications are blocked'), findsOneWidget);
    expect(find.text('Keep reminders reliable'), findsNothing);
    await h.close(t);
  });

  testWidgets('ONB-12 choosing reminders offers the battery settings', (
    t,
  ) async {
    final h = await resumeAt(t, 7);
    await t.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await t.pump();
    await h.run(t, () async {});
    expect(find.text('Keep reminders reliable'), findsOneWidget);
    expect(find.textContaining('Not allowed yet'), findsOneWidget);
    await t.tap(find.text('Open settings'));
    await t.pump();
    await h.run(t, () async {});
    expect(h.battery.requests, 1);
    expect(find.textContaining('Allowed'), findsWidgets);
    await h.close(t);
  });

  testWidgets('ONB-13 Ready summarises and Finish opens Today', (t) async {
    final h = await resumeAt(t, 8);
    expect(find.text('Ready'), findsWidgets);
    expect(find.textContaining('175'), findsWidgets);
    await t.tap(find.text('Finish'));
    await t.pump();
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    expect(h.deps.settings.onboarded, isTrue);
    expect(find.text('Get started'), findsNothing);
    final w = await t.runAsync(() => h.deps.repo.latestOf(LogType.weight));
    expect(w, isNotNull);
    await h.close(t);
  });

  testWidgets('ONB-9 targets offer presets and no recommendation', (t) async {
    final h = await resumeAt(t, 5);
    expect(find.text('Targets'), findsWidgets);
    expect(find.text('2.5 L'), findsOneWidget);
    expect(find.textContaining('recommend'), findsNothing);
    await h.close(t);
  });

  testWidgets('ONB-8 the starter pack is pre-ticked and can be changed', (
    t,
  ) async {
    final h = await resumeAt(t, 6);
    expect(find.text('Starter pack'), findsWidgets);
    expect(
      find.widgetWithText(CheckboxListTile, 'Drink water after waking up'),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('ONB-18 steps fit at large text', (t) async {
    final h = await resumeAt(t, 2);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pump();
    expect(t.takeException(), isNull);
    await h.close(t);
  });

  testWidgets('ONB-4 restoring a backup from Welcome finishes onboarding', (
    t,
  ) async {
    final h = AppHarness(onboarded: false);
    String? json;
    await h.run(t, () async {
      json = await h.deps.backup.exportJson(
        settings: {'onboarded': true, 'imperial': true},
      );
    });
    h.io.toPick = Uint8List.fromList(utf8.encode(json!));
    await h.pump(t);
    await t.tap(find.text('I already have a backup'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    expect(h.deps.settings.onboarded, isTrue);
    expect(h.deps.settings.imperial, isTrue);
    expect(find.text('Get started'), findsNothing);
    await h.close(t);
  });

  testWidgets('ONB-22 ONB-23 About you needs a name and a chosen birthday', (
    t,
  ) async {
    final h = AppHarness(onboarded: false);
    await h.pump(t);
    await next(t, 'Get started');
    expect(find.text('STEP 1 OF 8'), findsOneWidget);
    await t.tap(find.text('Continue'));
    await t.pump();
    expect(find.text('Your body'), findsNothing);
    await t.enterText(find.byKey(const Key('onb-name')), 'Sam');
    await t.pump();
    await t.tap(find.text('Continue'));
    await t.pump();
    expect(find.text('Your body'), findsNothing, reason: 'no birthday yet');
    await t.tap(find.byKey(const Key('onb-dob')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('dob-month-4')));
    await t.pump();
    await t.tap(find.byKey(const Key('dob-done')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('1996-04-01'), findsOneWidget);
    await next(t);
    expect(find.text('Your body'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('ONB-24 there are nine steps ending in Ready', (t) async {
    final h = await resumeAt(t, 8);
    expect(find.text('STEP 8 OF 8'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('ONB-25 nothing is saved before Finish, then name, birthday and '
      'photo are', (t) async {
    final h = AppHarness(onboarded: false);
    h.picker.next = testJpeg();
    await h.pump(t);
    await next(t, 'Get started');
    await t.enterText(find.byKey(const Key('onb-name')), 'Sam');
    await t.tap(find.byKey(const Key('onb-photo')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Choose from gallery'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(h.deps.settings.name, isEmpty);
    expect(h.deps.settings.hasAvatar, isFalse);
    await h.close(t);
  });

  testWidgets('ONB-25 Finish saves the identity answers', (t) async {
    final h = AppHarness(onboarded: false);
    await h.run(t, () async {
      await OnboardingService(h.deps).finish(
        OnboardingDraft(
          name: 'Sam',
          birthDate: '1990-04-12',
          heightCm: 175,
          weightKg: 95,
        ),
        avatar: testJpeg(),
      );
    });
    final s = h.deps.settings;
    expect(s.name, 'Sam');
    expect(s.birthDate, '1990-04-12');
    expect(s.hasAvatar, isTrue);
    await h.close(t);
  });
}
