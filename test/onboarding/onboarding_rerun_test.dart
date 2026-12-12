import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/onboarding/onboarding_flow.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('ONB-17 Settings can re-run setup without a skip or a restore', (
    t,
  ) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.deps.settings.setHeightCm(180);
      await h.deps.settings.setName('Sam');
      await h.deps.settings.setBirthDate('1990-04-12');
    });
    await h.pumpScreen(t, OnboardingFlow(deps: h.deps, rerun: true));
    expect(find.text('About you'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget, reason: 'ONB-26 prefilled');
    expect(find.text('1990-04-12'), findsOneWidget);
    expect(find.text('I already have a backup'), findsNothing);
    expect(find.textContaining('Skip'), findsNothing);
    final w = await t.runAsync(() => h.deps.repo.latestOf(LogType.weight));
    expect(w, isNull, reason: 'opening setup logs nothing');
    await h.close(t);
  });
}
