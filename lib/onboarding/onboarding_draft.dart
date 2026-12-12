import 'dart:convert';

import '../domain/age.dart';
import '../settings/app_settings.dart';

enum Aim { lose, maintain, gain, track }

/// The answers collected while onboarding. Nothing is written to the
/// database until the last step, so this is all that exists before then.
class OnboardingDraft {
  OnboardingDraft({
    this.step = 0,
    this.name = '',
    this.birthDate,
    this.imperial = false,
    this.heightCm,
    this.weightKg,
    this.aim = Aim.track,
    this.targetKg,
    Set<DashboardMetric>? tracks,
    Set<String>? starters,
    this.waterMl = 2500,
    this.kcal,
    Map<Reminder, int>? reminders,
  }) : tracks =
           tracks ??
           {
             DashboardMetric.water,
             DashboardMetric.calories,
             DashboardMetric.sleep,
             DashboardMetric.activity,
           },
       starters = starters ?? {},
       reminders = reminders ?? {};

  int step;
  String name;
  String? birthDate;
  bool imperial;
  double? heightCm;
  double? weightKg;
  Aim aim;
  double? targetKg;
  Set<DashboardMetric> tracks;
  Set<String> starters;
  int waterMl;
  double? kcal;
  Map<Reminder, int> reminders;

  static const heightRange = (50.0, 260.0);
  static const weightRange = (20.0, 500.0);

  /// First name and a real date of birth are both required.
  bool youValid(String today) =>
      cleanName(name).isNotEmpty &&
      birthDate != null &&
      validBirthDate(birthDate!, today);

  bool get aboutValid =>
      heightCm != null &&
      heightCm! >= heightRange.$1 &&
      heightCm! <= heightRange.$2 &&
      weightKg != null &&
      weightKg! >= weightRange.$1 &&
      weightKg! <= weightRange.$2;

  /// Lose needs a target below the current weight, gain one above it.
  bool get aimValid => switch (aim) {
    Aim.lose =>
      targetKg != null &&
          weightKg != null &&
          targetKg! >= weightRange.$1 &&
          targetKg! < weightKg!,
    Aim.gain =>
      targetKg != null &&
          weightKg != null &&
          targetKg! <= weightRange.$2 &&
          targetKg! > weightKg!,
    _ => true,
  };

  Map<String, dynamic> toJson() => {
    'step': step,
    'name': name,
    'birthDate': birthDate,
    'imperial': imperial,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'aim': aim.name,
    'targetKg': targetKg,
    'tracks': tracks.map((e) => e.name).toList(),
    'starters': starters.toList(),
    'waterMl': waterMl,
    'kcal': kcal,
    'reminders': {for (final e in reminders.entries) e.key.name: e.value},
  };

  String encode() => jsonEncode(toJson());

  static OnboardingDraft decode(String? raw) {
    if (raw == null) return OnboardingDraft();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final tracks = (j['tracks'] as List?)
          ?.map((e) => DashboardMetric.values.where((m) => m.name == e))
          .expand((e) => e)
          .toSet();
      final rem = <Reminder, int>{};
      (j['reminders'] as Map?)?.forEach((k, v) {
        final r = Reminder.values.where((r) => r.name == k);
        if (r.isNotEmpty) rem[r.first] = (v as num).toInt();
      });
      return OnboardingDraft(
        step: (j['step'] as num?)?.toInt() ?? 0,
        name: cleanName(j['name'] as String? ?? ''),
        birthDate: j['birthDate'] as String?,
        imperial: j['imperial'] as bool? ?? false,
        heightCm: (j['heightCm'] as num?)?.toDouble(),
        weightKg: (j['weightKg'] as num?)?.toDouble(),
        aim: Aim.values.firstWhere(
          (a) => a.name == j['aim'],
          orElse: () => Aim.track,
        ),
        targetKg: (j['targetKg'] as num?)?.toDouble(),
        tracks: (tracks == null || tracks.isEmpty) ? null : tracks,
        starters: (j['starters'] as List?)?.cast<String>().toSet(),
        waterMl: (j['waterMl'] as num?)?.toInt() ?? 2500,
        kcal: (j['kcal'] as num?)?.toDouble(),
        reminders: rem,
      );
    } catch (_) {
      return OnboardingDraft();
    }
  }
}

/// A habit or goal offered in the starter pack, tied to a tracker.
class Starter {
  const Starter(this.id, this.label, this.needs, {this.goal = false});
  final String id, label;
  final DashboardMetric needs;
  final bool goal;
}

const starterPack = [
  Starter('h_weigh', 'Morning weigh-in', DashboardMetric.weight),
  Starter('h_water', 'Drink water after waking up', DashboardMetric.water),
  Starter('h_walk', 'Walk 30 minutes', DashboardMetric.activity),
  Starter('h_mood', 'Record mood', DashboardMetric.mood),
  Starter('h_sleep', "Log last night's sleep", DashboardMetric.sleep),
  Starter('h_food', 'Log meals', DashboardMetric.calories),
  Starter('g_water', 'Daily water goal', DashboardMetric.water, goal: true),
  Starter('g_sleep', 'Daily sleep goal', DashboardMetric.sleep, goal: true),
  Starter(
    'g_workout',
    'Three workouts a week',
    DashboardMetric.activity,
    goal: true,
  ),
];

/// Starters that match what the user chose to track.
List<Starter> startersFor(Set<DashboardMetric> tracks) => [
  for (final s in starterPack)
    if (tracks.contains(s.needs)) s,
];
