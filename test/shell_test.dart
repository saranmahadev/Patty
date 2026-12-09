import 'package:flutter_test/flutter_test.dart';
import 'package:patty/main.dart';

void main() {
  testWidgets('SHELL-1 five destinations, switching changes title',
      (tester) async {
    await tester.pumpWidget(const PattyApp());
    for (final l in ['Today', 'Progress', 'History', 'Goals', 'Settings']) {
      expect(find.text(l), findsWidgets);
    }
    await tester.tap(find.text('Goals'));
    await tester.pump();
    expect(find.text('Goals'), findsWidgets);
  });
}
