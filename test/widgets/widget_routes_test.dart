import 'package:flutter_test/flutter_test.dart';
import 'package:patty/widgets/widget_routes.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  test('WGT-12 only known routes parse', () {
    expect(WidgetRoutes.parse('capture:mood')?.name, 'mood');
    expect(WidgetRoutes.parse('capture:workout')?.name, 'workout');
    expect(WidgetRoutes.parse('capture:weight')?.name, 'weight');
    expect(WidgetRoutes.parse('capture:food'), isNull);
    expect(WidgetRoutes.parse('today'), isNull);
    expect(WidgetRoutes.parse('capture:nope'), isNull);
    expect(WidgetRoutes.parse(''), isNull);
  });

  testWidgets('WGT-12 a waiting route opens its sheet once', (t) async {
    final h = AppHarness();
    h.widgets.pending = 'capture:mood';
    await h.pump(t);
    await h.run(t, () async {});
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('HOW ARE YOU?'), findsOneWidget);
    expect(h.widgets.pending, isNull);
    await h.close(t);
  });

  testWidgets('WGT-12 a route sent while open opens the sheet; junk does not', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    h.widgets.send('capture:nope');
    await _settle(t);
    expect(find.text('HOW ARE YOU?'), findsNothing);
    h.widgets.send('capture:mood');
    await _settle(t);
    expect(find.text('HOW ARE YOU?'), findsOneWidget);
    await h.close(t);
  });
}
