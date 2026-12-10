import 'package:flutter_test/flutter_test.dart';
import 'package:patty/domain/goals.dart';
import 'package:patty/domain/log.dart';
import 'package:patty/domain/log_type.dart';
import 'package:patty/onboarding/onboarding_draft.dart';
import 'package:patty/onboarding/onboarding_service.dart';
import 'package:patty/settings/app_settings.dart';

import '../support/app_harness.dart';

OnboardingDraft draft() => OnboardingDraft(
  heightCm: 175,
  weightKg: 95,
  aim: Aim.lose,
  targetKg: 80,
  tracks: {DashboardMetric.water, DashboardMetric.weight, DashboardMetric.mood},
  starters: {'h_weigh', 'h_mood', 'g_water'},
  waterMl: 2500,
  kcal: 1800,
  reminders: {Reminder.weight: 450},
);

void main() {
  late AppHarness h;
  setUp(() => h = AppHarness(onboarded: false));
  tearDown(() async => h.repoH.close());

  test('ONB-5 about you needs a valid height and weight', () {
    final d = OnboardingDraft();
    expect(d.aboutValid, isFalse);
    d.heightCm = 175;
    expect(d.aboutValid, isFalse);
    d.weightKg = 70;
    expect(d.aboutValid, isTrue);
    d.heightCm = 20;
    expect(d.aboutValid, isFalse);
    d.heightCm = 175;
    d.weightKg = 1000;
    expect(d.aboutValid, isFalse);
  });

  test('ONB-6 lose and gain need a target on the correct side', () {
    final d = OnboardingDraft(weightKg: 90, aim: Aim.lose);
    expect(d.aimValid, isFalse);
    d.targetKg = 95;
    expect(d.aimValid, isFalse);
    d.targetKg = 80;
    expect(d.aimValid, isTrue);
    d.aim = Aim.gain;
    expect(d.aimValid, isFalse);
    d.targetKg = 100;
    expect(d.aimValid, isTrue);
    d.aim = Aim.maintain;
    d.targetKg = null;
    expect(d.aimValid, isTrue);
    d.aim = Aim.track;
    expect(d.aimValid, isTrue);
  });

  test('ONB-8 starters follow what is tracked', () {
    final ids = startersFor({DashboardMetric.water, DashboardMetric.mood})
        .map((s) => s.id);
    expect(ids, containsAll(['h_water', 'h_mood', 'g_water']));
    expect(ids, isNot(contains('h_weigh')));
    expect(ids, isNot(contains('g_sleep')));
  });

  test('ONB-14 the draft survives being saved and read back', () {
    final d = draft()..step = 4;
    final back = OnboardingDraft.decode(d.encode());
    expect(back.step, 4);
    expect(back.heightCm, 175);
    expect(back.aim, Aim.lose);
    expect(back.targetKg, 80);
    expect(back.tracks, d.tracks);
    expect(back.starters, d.starters);
    expect(back.reminders, {Reminder.weight: 450});
    expect(OnboardingDraft.decode('not json').step, 0);
    expect(OnboardingDraft.decode(null).step, 0);
  });

  test('ONB-13 finishing creates everything the answers describe', () async {
    final d = draft();
    await OnboardingService(h.deps).finish(d);
    final s = h.deps.settings;
    expect(s.onboarded, isTrue);
    expect(s.heightCm, 175);
    expect(s.waterTargetMl, 2500);
    expect(s.kcalTarget, 1800);
    expect(s.weightTargetKg, 80);
    expect(s.dashboard, [
      DashboardMetric.water,
      DashboardMetric.weight,
      DashboardMetric.mood,
    ]);
    final w = await h.deps.repo.latestOf(LogType.weight);
    expect((w! as WeightLog).kg, 95);
    final goals = await h.deps.planner.goals();
    final weight = goals.singleWhere((g) => g.category == 'weight');
    expect(weight.target, 80);
    expect(weight.baseline, 95);
    expect(goals.any((g) => g.metric == GoalMetric.water), isTrue);
    final habits = (await h.deps.planner.habits()).map((x) => x.name);
    expect(habits, containsAll(['Morning weigh-in', 'Record mood']));
    expect(habits, isNot(contains('Drink water after waking up')));
    expect(s.reminders[Reminder.weight], 450);
    expect(h.scheduler.scheduled, hasLength(1));
  });

  test('ONB-10 with no reminders chosen nothing is scheduled', () async {
    await OnboardingService(h.deps).finish(draft()..reminders = {});
    expect(h.deps.settings.reminders, isEmpty);
    expect(h.scheduler.scheduled, isEmpty);
    expect(h.scheduler.permissionAsks, 0);
  });

  test('ONB-15 the finished flag is saved and travels in a backup', () async {
    await OnboardingService(h.deps).finish(draft());
    final json = h.deps.settings.toJson();
    expect(json['onboarded'], isTrue);
    final other = AppSettings.inMemory();
    await other.restoreFrom(json);
    expect(other.onboarded, isTrue);
    final old = AppSettings.inMemory();
    await old.restoreFrom({'imperial': true});
    expect(old.onboarded, isTrue, reason: 'settings from before onboarding');
  });

  test('ONB-16 delete all data returns to onboarding', () async {
    await OnboardingService(h.deps).finish(draft());
    await h.deps.settings.reset();
    expect(h.deps.settings.onboarded, isFalse);
  });

  test('ONB-17 running it again adds nothing twice', () async {
    final svc = OnboardingService(h.deps);
    await svc.finish(draft());
    await svc.finish(draft());
    final goals = await h.deps.planner.goals();
    expect(goals.where((g) => g.category == 'weight'), hasLength(1));
    expect(goals.where((g) => g.metric == GoalMetric.water), hasLength(1));
    final habits = await h.deps.planner.habits();
    expect(habits.where((x) => x.name == 'Record mood'), hasLength(1));
    final weights = await h.deps.repo.all(types: {LogType.weight});
    expect(weights, hasLength(1));
  });
}
