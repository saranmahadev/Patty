import 'package:flutter/widgets.dart' show Icon, Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/progress/tracker_figures.dart';

import '../support/app_harness.dart';

void main() {
  test('TRK-2 figures come from the window, with Nothing yet when empty', () {
    final none = trackerFigures(
      const <Log>[],
      today: '2026-11-22',
      imperial: false,
      waterTargetMl: 2500,
    );
    expect(none.values.toSet(), {'Nothing yet'});
    expect(
      none.keys,
      containsAll(['body', 'nutrition', 'water', 'sleep', 'workout', 'mood']),
    );
  });

  testWidgets('TRK-1 TRK-2 Insights is an icon at the top right; rows show a '
      'figure', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWeight(81.4, at: DateTime.utc(2026, 11, 20, 6));
      await h.repoH.repo.createWater(250, at: DateTime.utc(2026, 11, 22, 6));
      await h.repoH.repo.createMood(4, at: DateTime.utc(2026, 11, 22, 7));
    });
    await h.pump(t);
    await t.tap(find.text('Progress'));
    await t.pump(const Duration(milliseconds: 300));
    await h.run(t, () async {});
    expect(find.text('Insights'), findsNothing, reason: 'icon only, no text');
    final btn = find.byKey(const Key('insights-button'));
    expect(btn, findsOneWidget);
    expect(t.getSize(btn).width, greaterThanOrEqualTo(40));
    expect(t.getSize(btn).height, greaterThanOrEqualTo(40));
    expect(find.byTooltip('Insights'), findsOneWidget);
    expect(
      t.getTopRight(btn).dx,
      greaterThan(t.view.physicalSize.width - 120),
      reason: 'top right',
    );
    expect(find.text('81.4 kg'), findsOneWidget);
    expect(find.text('250 ml of 2.5 L'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Nothing yet'), findsWidgets);
    expect(
      find.descendant(of: btn, matching: find.byType(Icon)),
      findsOneWidget,
    );
    await h.close(t);
  });
}
