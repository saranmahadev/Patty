import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/nutrition/add_food_screen.dart';
import 'package:patty/nutrition/diary_screen.dart';
import 'package:patty/photos/photo_picker.dart';
import 'package:patty/weight/body_screen.dart';

import '../support/app_harness.dart';
import '../support/fake_photos.dart';

Future<void> settle(WidgetTester t, AppHarness h) async {
  await h.run(t, () async {});
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('PHO-8 the weigh-in sheet attaches a photo on save', (t) async {
    final h = AppHarness();
    h.picker.next = testJpeg();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Weight'));
    await settle(t, h);
    await t.enterText(find.byType(TextField).first, '80');
    await t.tap(find.text('Add photo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Choose from gallery'));
    await settle(t, h);
    expect(h.picker.asked, [PhotoSource.gallery]);
    expect(find.text('1 photo added'), findsOneWidget);
    await t.tap(find.text('Save'));
    await settle(t, h);
    final w = (await t.runAsync(() => h.repoH.repo.latestOf(LogType.weight)))!;
    final ph = await t.runAsync(() => h.deps.photos.forLog(w.id));
    expect(ph, hasLength(1));
    await h.close(t);
  });

  testWidgets('PHO-8 taking a photo asks the camera app', (t) async {
    final h = AppHarness();
    h.picker.next = testJpeg();
    await h.pump(t);
    await t.tap(find.widgetWithText(InkWell, 'Weight'));
    await settle(t, h);
    await t.tap(find.text('Add photo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Take a photo'));
    await settle(t, h);
    expect(h.picker.asked, [PhotoSource.camera]);
    await h.close(t);
  });

  Future<AppHarness> twoWeighIns(WidgetTester t) async {
    final h = AppHarness();
    await h.run(t, () async {
      final a = await h.deps.repo.createWeight(
        82,
        at: DateTime.utc(2026, 11, 1, 8),
      );
      final b = await h.deps.repo.createWeight(
        80,
        at: DateTime.utc(2026, 11, 15, 8),
      );
      await h.deps.photos.add(a, testJpeg());
      await h.deps.photos.add(b, testJpeg());
    });
    return h;
  }

  testWidgets('PHO-9 PHO-12 the Body screen shows thumbnails and opens one', (
    t,
  ) async {
    final h = await twoWeighIns(t);
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await settle(t, h);
    expect(find.text('Progress photos'), findsOneWidget);
    final strip = find.byKey(const Key('progress-strip'));
    expect(strip, findsOneWidget);
    expect(
      find.descendant(of: strip, matching: find.byType(Image)),
      findsNWidgets(2),
    );
    await t.tap(find.descendant(of: strip, matching: find.byType(Image)).first);
    await settle(t, h);
    expect(find.textContaining('15 Nov 2026'), findsOneWidget);
    expect(find.textContaining('80 kg'), findsWidgets);
    await h.close(t);
  });

  testWidgets('PHO-5 a photo can be removed from its full-size view', (t) async {
    final h = await twoWeighIns(t);
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await settle(t, h);
    final strip = find.byKey(const Key('progress-strip'));
    await t.tap(find.descendant(of: strip, matching: find.byType(Image)).first);
    await settle(t, h);
    await t.tap(find.text('Remove photo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Remove'));
    await settle(t, h);
    final left = await t.runAsync(() => h.deps.photos.progressPhotos());
    expect(left, hasLength(1));
    await h.close(t);
  });

  testWidgets('PHO-10 Compare shows two photos with dates and no verdict', (
    t,
  ) async {
    final h = await twoWeighIns(t);
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await settle(t, h);
    await t.tap(find.text('Compare'));
    await settle(t, h);
    expect(find.text('Before'), findsOneWidget);
    expect(find.text('After'), findsOneWidget);
    expect(find.textContaining('1 Nov 2026'), findsOneWidget);
    expect(find.textContaining('82 kg'), findsOneWidget);
    expect(find.textContaining('15 Nov 2026'), findsOneWidget);
    expect(find.textContaining('80 kg'), findsOneWidget);
    for (final w in ['better', 'worse', 'improv', 'lost', 'gained']) {
      expect(find.textContaining(w), findsNothing);
    }
    await h.close(t);
  });

  testWidgets('PHO-9 with fewer than two photos there is no Compare', (
    t,
  ) async {
    final h = AppHarness();
    await h.pumpScreen(t, BodyScreen(deps: h.deps));
    await settle(t, h);
    expect(find.textContaining('Add a photo when you log your weight'), findsOneWidget);
    expect(find.text('Compare'), findsNothing);
    await h.close(t);
  });

  testWidgets('PHO-11 Add food has Add photo and the diary shows the thumbnail', (
    t,
  ) async {
    final h = AppHarness();
    h.picker.next = testJpeg();
    await h.run(t, () => h.deps.library.seedIfEmpty());
    await h.pumpScreen(
      t,
      AddFoodScreen(deps: h.deps, meal: MealType.breakfast),
    );
    await h.run(t, () async {});
    await t.enterText(find.byType(TextField), 'banana');
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    await t.tap(find.text('Banana'));
    await settle(t, h);
    await t.tap(find.text('Add photo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Choose from gallery'));
    await settle(t, h);
    await t.tap(find.text('Log'));
    await settle(t, h);
    final f = (await t.runAsync(() => h.deps.repo.all()))!.single as FoodLog;
    expect(await t.runAsync(() => h.deps.photos.forLog(f.id)), hasLength(1));
    await h.pumpScreen(t, DiaryScreen(deps: h.deps));
    await settle(t, h);
    expect(find.byKey(Key('meal-photo-${f.id}')), findsOneWidget);
    await h.close(t);
  });
}
