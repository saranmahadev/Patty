import 'package:flutter/widgets.dart' show EditableText, Key;
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/age.dart';
import 'package:patty/photos/photo_service.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/settings/profile_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_photos.dart';

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> _settings(AppHarness h, WidgetTester t) async {
  await h.pump(t);
  await t.tap(find.text('Settings'));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  test(
    'PRO-1 the name is trimmed and capped; the photo flag round-trips',
    () async {
      final s = AppSettings.inMemory();
      await s.setName('  Samantha  ');
      expect(s.name, 'Samantha');
      await s.setName('x' * 60);
      expect(s.name.length, 40);
      await s.setAvatarVersion(3);
      final copy = AppSettings.inMemory();
      await copy.restoreFrom(s.toJson());
      expect(copy.name.length, 40);
      expect(copy.avatarVersion, 3);
      expect(copy.hasAvatar, isTrue);
      await s.reset();
      expect(s.name, isEmpty);
      expect(s.hasAvatar, isFalse);
    },
  );

  test('PRO-2 age counts whole years and birth dates are checked', () {
    expect(ageOn('1990-04-12', '2026-04-11'), 35);
    expect(ageOn('1990-04-12', '2026-04-12'), 36);
    expect(ageOn('1990-12-31', '2026-11-22'), 35);
    expect(ageOn('2030-01-01', '2026-11-22'), isNull);
    expect(ageOn('nope', '2026-11-22'), isNull);
    expect(validBirthDate('1990-04-12', '2026-11-22'), isTrue);
    expect(validBirthDate('1990-13-40', '2026-11-22'), isFalse);
    expect(validBirthDate('2026-11-22', '2026-11-22'), isFalse);
    expect(validBirthDate('1899-01-01', '2026-11-22'), isFalse);
    expect(validBirthDate('1990-4-2', '2026-11-22'), isFalse);
    expect(greetingFor(5), 'Good morning');
    expect(greetingFor(11), 'Good morning');
    expect(greetingFor(12), 'Good afternoon');
    expect(greetingFor(17), 'Good afternoon');
    expect(greetingFor(18), 'Good evening');
  });

  testWidgets(
    'PRO-3 the profile photo is stored, kept, backed up and removed',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        final p = h.deps.photos;
        await p.setAvatar(testJpeg(w: 2400, h: 1800, exif: true));
        expect(await p.readAvatar(), isNotNull);
        expect(h.vault.files.keys, contains(PhotoService.avatarId));
        expect(await p.sweep(), 0, reason: 'never swept as a stray file');
        expect(h.vault.files.keys, contains(PhotoService.avatarId));
        final zip = await p.exportFull();
        expect(zip.keys, contains(PhotoService.avatarId));
        await p.removeAvatar();
        expect(await p.readAvatar(), isNull);
        await p.afterRestore(zip);
        expect(await p.readAvatar(), isNotNull, reason: 'restore puts it back');
        await p.afterRestore({});
        expect(
          await p.readAvatar(),
          isNull,
          reason: 'a backup with none clears',
        );
      });
      await h.close(t);
    },
  );

  testWidgets('PRO-4 SET-1 the profile card shows the facts and the initial', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      final s = h.deps.settings;
      await s.setName('Sam');
      await s.setBirthDate('1990-04-12');
      await s.setHeightCm(180);
      await h.repoH.repo.createWeight(81, at: DateTime.utc(2026, 11, 22, 6));
    });
    await _settings(h, t);
    await h.run(t, () async {});
    expect(find.text('Sam'), findsWidgets);
    expect(find.byKey(const Key('avatar-initial')), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    expect(find.text('36'), findsOneWidget, reason: 'age on 2026-11-22');
    expect(find.text('180 cm'), findsOneWidget);
    expect(find.text('81 kg'), findsOneWidget);
    expect(find.text('25'), findsOneWidget, reason: 'BMI 81 / 1.8^2');
    await _tap(t, find.byKey(const Key('profile-card')));
    expect(find.text('Edit profile'), findsWidgets);
    await h.close(t);
  });

  testWidgets('SET-2 Edit profile changes photo, name, birthday and height', (
    t,
  ) async {
    final h = AppHarness();
    await h.pumpScreen(t, ProfileScreen(deps: h.deps));
    h.picker.next = testJpeg();
    await _tap(t, find.text('Change photo'));
    await _tap(t, find.text('Choose from gallery'));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(h.deps.settings.hasAvatar, isTrue);
    await _tap(t, find.text('Change photo'));
    await _tap(t, find.text('Remove photo'));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(h.deps.settings.hasAvatar, isFalse);

    await _tap(t, find.text('Name'));
    await t.enterText(find.byType(EditableText).last, 'Alex');
    await _tap(t, find.text('Save'));
    expect(h.deps.settings.name, 'Alex');
    await _tap(t, find.text('Name'));
    await t.enterText(find.byType(EditableText).last, '   ');
    await _tap(t, find.text('Save'));
    expect(h.deps.settings.name, 'Alex', reason: 'blank refused');

    await _tap(t, find.text('Date of birth'));
    await _tap(t, find.byKey(const Key('dob-month-4')));
    await _tap(t, find.byKey(const Key('dob-done')));
    expect(h.deps.settings.birthDate, '1996-04-01');
    await h.close(t);
  });

  testWidgets('SET-3 SET-5 rows sit in typed groups with their values', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.settings.setReminder(Reminder.water, 600);
    });
    await _settings(h, t);
    for (final g in [
      'TRACKING',
      'APPEARANCE',
      'PRIVACY AND SECURITY',
      'DATA',
      'CONNECTIONS',
      'SETUP AND ABOUT',
    ]) {
      await t.ensureVisible(find.text(g));
      expect(find.text(g), findsOneWidget, reason: g);
    }
    expect(find.text('1 on'), findsOneWidget);
    expect(find.text('Off'), findsWidgets);
    await h.close(t);
  });

  testWidgets('SET-4 theme and units change inline', (t) async {
    final h = AppHarness();
    await _settings(h, t);
    expect(find.byIcon(Icons.wb_sunny_outlined), findsOneWidget);
    expect(find.byIcon(Icons.straighten), findsWidgets);
    await _tap(t, find.text('Dark'));
    expect(h.deps.settings.theme, ThemePref.dark);
    await _tap(t, find.text('Auto'));
    expect(h.deps.settings.theme, ThemePref.system);
    await _tap(t, find.text('Imperial units'));
    expect(h.deps.settings.imperial, isTrue);
    await h.close(t);
  });

  testWidgets('TDY-1 Today greets by name and time of day', (t) async {
    final h = AppHarness();
    await h.run(t, () => h.deps.settings.setName('Sam'));
    await h.pump(t);
    expect(find.text('GOOD MORNING, SAM'), findsOneWidget);
    await h.close(t);
    final g = AppHarness();
    await g.pump(t);
    expect(find.text('TODAY'), findsWidgets);
    await g.close(t);
  });
}
