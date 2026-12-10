import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/design/widgets.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('TODAY-5 empty day shows the date, tiles and quick logging', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    expect(find.text('Sunday, November 22'), findsOneWidget);
    expect(find.text('WATER'), findsWidgets);
    expect(find.text('of 2.5 L'), findsOneWidget);
    expect(
      find.text('Nothing logged yet. Tap a tracker above.'),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('WAT-1 one tap on a serving logs it and the total updates', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Water'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await h.run(t, () async {});
    await t.tap(find.text('250 ml'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: find.byType(PattyRow), matching: find.text('250 ml')),
      findsOneWidget,
    );
    await h.close(t);
  });

  testWidgets('TODAY-6 deleting a log offers undo', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(500);
    });
    await h.pump(t);
    await t.pump(const Duration(milliseconds: 100));
    final row = find.descendant(
      of: find.byType(PattyRow),
      matching: find.text('500 ml'),
    );
    await t.tap(row);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Delete'));
    await h.run(t, () async {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Water deleted'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: find.byType(PattyRow), matching: find.text('500 ml')),
      findsOneWidget,
    );
    await h.close(t);
  });
}
