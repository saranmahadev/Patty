import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/design/widgets.dart';
import 'package:patty/weight/body_screen.dart';

import '../support/app_harness.dart';

Finder rowText(String s) =>
    find.descendant(of: find.byType(PattyRow), matching: find.text(s));

void main() {
  testWidgets('WGT-1 weigh-in from Today is prefilled and saved in one edit', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWeight(95.4, at: DateTime.utc(2026, 11, 21, 7));
    });
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Weight'));
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('95.4'), findsOneWidget); // prefilled with the last weight
    await t.enterText(find.byType(TextField).first, '95.2');
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    expect(rowText('95.2 kg'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('WGT-2 Body shows current weight, change, BMI and measurements', (
    t,
  ) async {
    final h = AppHarness();
    await h.deps.settings.setHeightCm(175);
    await h.run(t, () async {
      final r = h.repoH.repo;
      await r.createWeight(97, at: DateTime.utc(2026, 11, 10, 7));
      await r.createWeight(95, at: DateTime.utc(2026, 11, 22, 7));
      await r.createMeasurement('waist', 98, at: DateTime.utc(2026, 11, 10));
      await r.createMeasurement('waist', 96.5, at: DateTime.utc(2026, 11, 22));
    });
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.text('95 kg'), findsWidgets); // current weight
    expect(find.text('-2 kg'), findsOneWidget); // change over 30 days
    expect(find.text('31'), findsOneWidget); // BMI 95 / 1.75^2 = 31.0
    expect(find.text('Waist'), findsWidgets);
    expect(find.textContaining('-1.5 cm since first'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('WGT-3 imperial units show and save pounds', (t) async {
    final h = AppHarness();
    await h.deps.settings.setImperial(true);
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Weight'));
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField).first, '220');
    await t.tap(find.text('Save'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    final saved = await t.runAsync(() => h.repoH.repo.all());
    expect((saved!.single as dynamic).kg, closeTo(99.79, 0.01));
    await h.close(t);
  });
}
