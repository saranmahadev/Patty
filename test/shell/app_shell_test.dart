import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('SHELL-1 five destinations; switching changes the page', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    for (final l in ['Today', 'Progress', 'History', 'Habits', 'Settings']) {
      expect(find.text(l), findsWidgets);
    }
    await t.tap(find.text('Habits').last);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sunday, November 22'), findsNothing);
    await h.close(t);
  });
}
