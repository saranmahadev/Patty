import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/health/hc_models.dart';
import 'package:patty/health/health_screens.dart';
import 'package:patty/domain/log_type.dart';

import '../support/app_harness.dart';
import '../support/fake_health.dart';

final recent = DateTime.utc(2026, 11, 20, 7);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('HC-1 HC-2 the screen starts with everything off and asks for '
      'permission when a switch goes on', (t) async {
    final h = AppHarness();
    await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('hc-write-weight')), findsOneWidget);
    expect(
      t.widget<Switch>(find.byKey(const Key('hc-write-weight'))).value,
      isFalse,
    );
    expect(h.healthStore.permissionAsks, 0);
    await _tap(t, find.byKey(const Key('hc-write-weight')));
    expect(h.healthStore.permissionAsks, 1);
    expect(h.healthStore.askedWrite, {HcType.weight});
    expect(h.deps.settings.hcWrite, {HcType.weight});
    await h.close(t);
  });

  testWidgets('HC-1 a refused permission leaves the switch off and says so', (
    t,
  ) async {
    final h = AppHarness();
    h.healthStore.grant = false;
    await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
    await t.pump(const Duration(milliseconds: 100));
    await _tap(t, find.byKey(const Key('hc-read-water')));
    expect(h.deps.settings.hcRead, isEmpty);
    expect(find.byKey(const Key('hc-message')), findsOneWidget);
    await h.close(t);
  });

  testWidgets('HC-2 when Health Connect is missing the screen says so', (
    t,
  ) async {
    final h = AppHarness();
    h.healthStore.avail = HcAvailability.notInstalled;
    await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('hc-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('hc-write-weight')), findsNothing);
    await h.close(t);
  });

  testWidgets(
    'HC-9 HC-15 Today shows a row only while something is waiting, and '
    'Incoming accepts it',
    (t) async {
      final h = AppHarness();
      await h.pump(t);
      expect(find.byKey(const Key('hc-today-row')), findsNothing);
      await h.run(t, () async {
        await h.deps.settings.setHcRead({HcType.weight});
        h.healthStore.records.add(foreignWeight('a', recent, 82));
        await h.deps.health.syncNow();
      });
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('1 new from Health Connect'), findsOneWidget);
      await _tap(t, find.byKey(const Key('hc-today-row')));
      await h.run(t, () async {});
      expect(find.textContaining('from Scale app'), findsWidgets);
      await _tap(t, find.text('Accept'));
      await h.run(t, () async {});
      expect(find.byKey(const Key('hc-empty')), findsOneWidget);
      await h.close(t);
    },
  );

  testWidgets('HC-11 a possible duplicate is shown beside my log with three '
      'choices', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.settings.setHcRead({HcType.weight});
      await h.deps.repo.createWeight(80);
      h.healthStore.records.add(
        foreignWeight('a', DateTime.utc(2026, 11, 22, 7, 55), 81),
      );
      await h.deps.health.syncNow();
    });
    await h.pumpScreen(t, IncomingScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.byKey(const Key('hc-dup-a')), findsOneWidget);
    expect(find.text('Keep mine'), findsOneWidget);
    expect(find.text('Use theirs'), findsOneWidget);
    expect(find.text('Keep both'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    await _tap(t, find.text('Keep both'));
    await h.run(t, () async {});
    expect(
      (await t.runAsync(() => h.deps.repo.all(types: {LogType.weight})))!,
      hasLength(2),
    );
    await h.close(t);
  });

  testWidgets('HC-12 standing choices are listed and can be cleared', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.settings.setHcRule('weight|com.scale.app', 'accept');
    });
    await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Always accept'), findsOneWidget);
    await _tap(t, find.byKey(const Key('hc-clear-weight|com.scale.app')));
    expect(h.deps.settings.hcRules, isEmpty);
    await h.close(t);
  });

  testWidgets('HC-16 Disconnect asks whether to keep imported logs', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.settings.setHcRead({HcType.weight});
    });
    await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
    await t.pump(const Duration(milliseconds: 100));
    await _tap(t, find.text('Disconnect').last);
    expect(find.text('Keep them'), findsOneWidget);
    expect(find.text('Remove them'), findsOneWidget);
    await _tap(t, find.text('Keep them'));
    await h.run(t, () async {});
    expect(h.deps.settings.hcRead, isEmpty);
    await h.close(t);
  });

  group('select all', () {
    testWidgets('HCA-1 HCA-2 one switch turns on every type with one ask', (
      t,
    ) async {
      final h = AppHarness();
      await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('hc-write-all')), findsOneWidget);
      expect(find.byKey(const Key('hc-read-all')), findsOneWidget);
      await _tap(t, find.byKey(const Key('hc-write-all')));
      expect(h.healthStore.permissionAsks, 1);
      expect(h.healthStore.askedWrite, HcType.values.toSet());
      expect(h.deps.settings.hcWrite, HcType.values.toSet());
      expect(h.deps.settings.hcRead, isEmpty);
      await _tap(t, find.byKey(const Key('hc-read-all')));
      expect(h.healthStore.askedRead, HcType.values.toSet());
      expect(h.healthStore.askedWrite, HcType.values.toSet());
      expect(h.deps.settings.hcRead, HcType.values.toSet());
      await h.close(t);
    });

    testWidgets('HCA-2 a refusal leaves everything off and says so', (t) async {
      final h = AppHarness();
      h.healthStore.grant = false;
      await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
      await t.pump(const Duration(milliseconds: 100));
      await _tap(t, find.byKey(const Key('hc-read-all')));
      expect(h.deps.settings.hcRead, isEmpty);
      expect(
        t.widget<Switch>(find.byKey(const Key('hc-read-all'))).value,
        isFalse,
      );
      expect(find.byKey(const Key('hc-message')), findsOneWidget);
      await h.close(t);
    });

    testWidgets('HCA-3 turning it off clears every type without asking', (
      t,
    ) async {
      final h = AppHarness();
      await h.deps.settings.setHcWrite(HcType.values.toSet());
      await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
      await t.pump(const Duration(milliseconds: 100));
      expect(
        t.widget<Switch>(find.byKey(const Key('hc-write-all'))).value,
        isTrue,
      );
      await _tap(t, find.byKey(const Key('hc-write-all')));
      expect(h.deps.settings.hcWrite, isEmpty);
      expect(h.healthStore.permissionAsks, 0);
      await h.close(t);
    });

    testWidgets('HCA-4 the All switch follows the single switches', (t) async {
      final h = AppHarness();
      await h.deps.settings.setHcWrite(
        HcType.values.where((x) => x != HcType.food).toSet(),
      );
      await h.pumpScreen(t, HealthConnectScreen(deps: h.deps));
      await t.pump(const Duration(milliseconds: 100));
      bool all() =>
          t.widget<Switch>(find.byKey(const Key('hc-write-all'))).value;
      expect(all(), isFalse);
      await _tap(t, find.byKey(const Key('hc-write-food')));
      expect(all(), isTrue);
      await _tap(t, find.byKey(const Key('hc-write-water')));
      expect(all(), isFalse);
      await h.close(t);
    });
  });
}
