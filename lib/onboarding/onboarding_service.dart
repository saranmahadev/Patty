import 'dart:typed_data';

import '../app/deps.dart';
import '../domain/goals.dart';
import '../domain/log_type.dart';
import '../domain/log.dart';
import '../domain/units.dart';
import '../settings/app_settings.dart';
import 'onboarding_draft.dart';

/// Applies the onboarding answers in one go, so going back never leaves
/// anything behind. Safe to run again: it only adds what is missing.
class OnboardingService {
  OnboardingService(this.deps);
  final AppDeps deps;

  /// Default reminder times, in minutes after midnight.
  static const defaultTimes = {
    Reminder.weight: 7 * 60 + 30,
    Reminder.water: 10 * 60,
    Reminder.meals: 12 * 60 + 30,
    Reminder.sleep: 8 * 60,
    Reminder.mood: 20 * 60,
  };

  /// [avatar] is saved as the profile photo only when given.
  Future<void> finish(OnboardingDraft d, {Uint8List? avatar}) async {
    final s = deps.settings;
    final today = deps.today;
    if (d.name.trim().isNotEmpty) await s.setName(d.name);
    if (d.birthDate != null) await s.setBirthDate(d.birthDate);
    if (avatar != null) {
      try {
        await deps.photos.setAvatar(avatar);
        await s.setAvatarVersion(s.avatarVersion + 1);
      } on FormatException {
        // Not an image: carry on without a photo.
      }
    }
    await s.setImperial(d.imperial);
    await s.setHeightCm(d.heightCm);
    await s.setWaterTargetMl(d.waterMl);
    if (d.kcal != null) await s.setKcalTarget(d.kcal!);
    await s.setDashboard([
      for (final m in DashboardMetric.values)
        if (d.tracks.contains(m)) m,
    ]);

    final latest = await deps.repo.latestOf(LogType.weight);
    if (d.weightKg != null &&
        (latest is! WeightLog || (latest.kg - d.weightKg!).abs() > 0.001)) {
      await deps.repo.createWeight(d.weightKg!);
    }

    final goals = await deps.planner.goals();
    Future<void> goal(
      String name,
      String category,
      GoalKind kind,
      GoalMetric metric,
      double target, {
      double? baseline,
    }) async {
      if (goals.any((g) => g.name == name)) return;
      await deps.planner.createGoal(
        name: name,
        category: category,
        kind: kind,
        metric: metric,
        target: target,
        startDate: today,
        baseline: baseline,
      );
    }

    if ((d.aim == Aim.lose || d.aim == Aim.gain) && d.targetKg != null) {
      await s.setWeightTargetKg(d.targetKg);
      await goal(
        'Reach ${Units.num1(Units.kgToDisplay(d.targetKg!, imperial: d.imperial))} '
            '${Units.weightUnit(d.imperial)}',
        'weight',
        GoalKind.target,
        GoalMetric.weight,
        d.targetKg!,
        baseline: d.weightKg,
      );
    }

    final habits = await deps.planner.habits();
    Future<void> habit(String name, String icon, String category) async {
      if (habits.any((h) => h.name == name)) return;
      await deps.planner.createHabit(
        name: name,
        icon: icon,
        category: category,
        startDate: today,
      );
    }

    for (final st in startersFor(d.tracks)) {
      if (!d.starters.contains(st.id)) continue;
      switch (st.id) {
        case 'h_weigh':
          await habit(st.label, 'scale', 'weight');
        case 'h_water':
          await habit(st.label, 'water', 'water');
        case 'h_walk':
          await habit(st.label, 'walk', 'workout');
        case 'h_mood':
          await habit(st.label, 'mood', 'mood');
        case 'h_sleep':
          await habit(st.label, 'moon', 'sleep');
        case 'h_food':
          await habit(st.label, 'food', 'nutrition');
        case 'g_water':
          await goal(
            st.label,
            'water',
            GoalKind.daily,
            GoalMetric.water,
            d.waterMl.toDouble(),
          );
        case 'g_sleep':
          await goal(
            st.label,
            'sleep',
            GoalKind.daily,
            GoalMetric.sleep,
            s.sleepTargetMin / 60,
          );
        case 'g_workout':
          await goal(
            st.label,
            'workout',
            GoalKind.weekly,
            GoalMetric.workouts,
            3,
          );
      }
    }

    for (final e in d.reminders.entries) {
      await deps.reminders.enable(e.key, e.value);
    }
    await s.setOnboarded(true);
  }
}
