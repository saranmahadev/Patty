import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _six = ['Weight', 'Food', 'Water', 'Sleep', 'Workout', 'Mood'];

Future<void> _open(WidgetTester t) async {
  await t.tap(find.byKey(const Key('quick-log')));
  await t.pump();
  await t.pump(const Duration(milliseconds: 700));
}

void main() {
  testWidgets('QL-1 a plus in the top right replaces the Quick logging row', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    expect(find.byKey(const Key('quick-log')), findsOneWidget);
    expect(find.bySemanticsLabel('Quick log'), findsOneWidget);
    expect(find.text('QUICK LOGGING'), findsNothing);
    expect(find.byKey(const Key('quick-log-node-water')), findsNothing);
    final box = t.getRect(find.byKey(const Key('quick-log')));
    final screen = t.view.physicalSize / t.view.devicePixelRatio;
    expect(box.center.dx > screen.width * .7, isTrue);
    expect(box.center.dy < 220, isTrue);
    await h.close(t);
  });

  testWidgets('QL-2 the ring offers the six trackers, each large enough', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await _open(t);
    for (final n in _six) {
      final node = find.byKey(Key('quick-log-node-${n.toLowerCase()}'));
      expect(node, findsOneWidget, reason: n);
      expect(find.bySemanticsLabel('Log ${n.toLowerCase()}'), findsOneWidget);
      final r = t.getRect(node);
      expect(r.width >= 48 && r.height >= 48, isTrue, reason: n);
    }
    await h.close(t);
  });

  testWidgets('QL-3 choosing a tracker closes the ring and opens its sheet', (
    t,
  ) async {
    final h = AppHarness();
    await h.pump(t);
    await _open(t);
    await t.tap(find.byKey(const Key('quick-log-node-water')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('quick-log-node-water')), findsNothing);
    expect(find.textContaining('250'), findsWidgets);
    await h.close(t);
  });

  testWidgets('QL-4 the close button, the scrim and Back close it', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await _open(t);
    await t.tap(find.byKey(const Key('quick-log-close')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('quick-log-node-water')), findsNothing);

    await _open(t);
    await t.tapAt(const Offset(10, 700));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('quick-log-node-water')), findsNothing);

    await _open(t);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('quick-log-node-water')), findsNothing);
    expect(find.byKey(const Key('quick-log')), findsOneWidget);
    await h.close(t);
  });

  testWidgets('QL-5 with reduced motion the ring is there at once', (t) async {
    final h = AppHarness();
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await h.pump(t);
    await t.tap(find.byKey(const Key('quick-log')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(find.byKey(const Key('quick-log-node-mood')), findsOneWidget);
    await t.tap(find.byKey(const Key('quick-log-node-mood')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('quick-log-node-mood')), findsNothing);
    await h.close(t);
  });
}
