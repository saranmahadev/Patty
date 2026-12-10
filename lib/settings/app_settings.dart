import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Where settings JSON is kept. Tests use [MemorySettingsStore].
abstract class SettingsStore {
  Future<String?> read();
  Future<void> write(String json);
}

class MemorySettingsStore implements SettingsStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String json) async => value = json;
}

class FileSettingsStore implements SettingsStore {
  FileSettingsStore(this.file);
  final File file;
  @override
  Future<String?> read() async =>
      file.existsSync() ? file.readAsString() : null;
  @override
  Future<void> write(String json) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(json);
  }
}

enum ThemePref { system, light, dark }

/// Dashboard tiles the user can show.
enum DashboardMetric { water, calories, sleep, activity, weight, mood }

enum Reminder { weight, water, meals, sleep, mood }

/// User preferences and targets. Every setter notifies at once, then writes.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store);
  AppSettings.inMemory({bool onboarded = false})
    : _store = MemorySettingsStore() {
    _onboarded = onboarded;
  }

  final SettingsStore _store;

  bool _onboarded = false;
  String? _onboardingDraft;

  ThemePref _theme = ThemePref.system;
  bool _imperial = false;
  double? _heightCm;
  String? _birthDate;
  int _waterTargetMl = 2500;
  List<int> _servingsMl = [150, 250, 500];
  double _kcalTarget = 1800;
  double _proteinTarget = 100;
  int _sleepTargetMin = 480;
  double? _weightTargetKg;
  int _graceDays = 1;
  List<DashboardMetric> _dashboard = [
    DashboardMetric.water,
    DashboardMetric.calories,
    DashboardMetric.sleep,
    DashboardMetric.activity,
  ];
  Set<String> _nutrients = {'kcal', 'protein', 'carbs', 'fat'};
  final Map<Reminder, int> _reminders =
      {}; // minutes since midnight; off if absent

  /// False on a fresh install until the setup steps are finished. Settings
  /// written before onboarding existed count as finished.
  bool get onboarded => _onboarded;

  /// Answers given so far while onboarding, as JSON (null when not started).
  String? get onboardingDraft => _onboardingDraft;
  ThemePref get theme => _theme;
  bool get imperial => _imperial;
  double? get heightCm => _heightCm;
  String? get birthDate => _birthDate;
  int get waterTargetMl => _waterTargetMl;
  List<int> get servingsMl => List.unmodifiable(_servingsMl);
  double get kcalTarget => _kcalTarget;
  double get proteinTarget => _proteinTarget;
  int get sleepTargetMin => _sleepTargetMin;
  double? get weightTargetKg => _weightTargetKg;
  int get graceDays => _graceDays;
  List<DashboardMetric> get dashboard => List.unmodifiable(_dashboard);
  Set<String> get nutrients => Set.unmodifiable(_nutrients);
  Map<Reminder, int> get reminders => Map.unmodifiable(_reminders);

  Future<void> load() async {
    final raw = await _store.read();
    if (raw == null) return;
    try {
      _apply(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {
      // A damaged file falls back to defaults rather than blocking launch.
    }
  }

  /// Replaces every preference with the ones in [j] (used by restore).
  Future<void> restoreFrom(Map<String, dynamic> j) async {
    await reset();
    try {
      _apply(j);
    } catch (_) {}
    await _save();
  }

  void _apply(Map<String, dynamic> j) {
    _theme = ThemePref.values.firstWhere(
      (t) => t.name == j['theme'],
      orElse: () => ThemePref.system,
    );
    _imperial = j['imperial'] as bool? ?? false;
    _heightCm = (j['heightCm'] as num?)?.toDouble();
    _birthDate = j['birthDate'] as String?;
    _waterTargetMl = (j['waterTargetMl'] as num?)?.toInt() ?? 2500;
    _servingsMl =
        (j['servingsMl'] as List?)?.map((e) => (e as num).toInt()).toList() ??
        [150, 250, 500];
    _kcalTarget = (j['kcalTarget'] as num?)?.toDouble() ?? 1800;
    _proteinTarget = (j['proteinTarget'] as num?)?.toDouble() ?? 100;
    _sleepTargetMin = (j['sleepTargetMin'] as num?)?.toInt() ?? 480;
    _weightTargetKg = (j['weightTargetKg'] as num?)?.toDouble();
    _graceDays = (j['graceDays'] as num?)?.toInt() ?? 1;
    final d = (j['dashboard'] as List?)
        ?.map((e) => DashboardMetric.values.where((m) => m.name == e))
        .expand((e) => e)
        .toList();
    if (d != null && d.isNotEmpty) _dashboard = d;
    final n = (j['nutrients'] as List?)?.cast<String>();
    if (n != null && n.isNotEmpty) _nutrients = n.toSet();
    _onboarded = j['onboarded'] as bool? ?? true;
    _onboardingDraft = j['onboardingDraft'] as String?;
    _reminders.clear();
    (j['reminders'] as Map?)?.forEach((k, v) {
      final r = Reminder.values.where((r) => r.name == k);
      if (r.isNotEmpty) _reminders[r.first] = (v as num).toInt();
    });
  }

  Map<String, dynamic> toJson() => {
    'onboarded': _onboarded,
    'onboardingDraft': _onboardingDraft,
    'theme': _theme.name,
    'imperial': _imperial,
    'heightCm': _heightCm,
    'birthDate': _birthDate,
    'waterTargetMl': _waterTargetMl,
    'servingsMl': _servingsMl,
    'kcalTarget': _kcalTarget,
    'proteinTarget': _proteinTarget,
    'sleepTargetMin': _sleepTargetMin,
    'weightTargetKg': _weightTargetKg,
    'graceDays': _graceDays,
    'dashboard': _dashboard.map((e) => e.name).toList(),
    'nutrients': _nutrients.toList(),
    'reminders': {for (final e in _reminders.entries) e.key.name: e.value},
  };

  Future<void> _save() async {
    notifyListeners();
    await _store.write(jsonEncode(toJson()));
  }

  Future<void> setOnboarded(bool v) async {
    _onboarded = v;
    if (v) _onboardingDraft = null;
    await _save();
  }

  Future<void> setOnboardingDraft(String? v) async {
    _onboardingDraft = v;
    await _save();
  }

  Future<void> setTheme(ThemePref v) async {
    _theme = v;
    await _save();
  }

  Future<void> setImperial(bool v) async {
    _imperial = v;
    await _save();
  }

  Future<void> setHeightCm(double? v) async {
    _heightCm = v;
    await _save();
  }

  Future<void> setBirthDate(String? v) async {
    _birthDate = v;
    await _save();
  }

  Future<void> setWaterTargetMl(int v) async {
    _waterTargetMl = v;
    await _save();
  }

  Future<void> setServingsMl(List<int> v) async {
    _servingsMl = List.of(v);
    await _save();
  }

  Future<void> setKcalTarget(double v) async {
    _kcalTarget = v;
    await _save();
  }

  Future<void> setProteinTarget(double v) async {
    _proteinTarget = v;
    await _save();
  }

  Future<void> setSleepTargetMin(int v) async {
    _sleepTargetMin = v;
    await _save();
  }

  Future<void> setWeightTargetKg(double? v) async {
    _weightTargetKg = v;
    await _save();
  }

  Future<void> setGraceDays(int v) async {
    _graceDays = v.clamp(0, 3);
    await _save();
  }

  Future<void> setDashboard(List<DashboardMetric> v) async {
    if (v.isEmpty) return;
    _dashboard = List.of(v);
    await _save();
  }

  Future<void> setNutrients(Set<String> v) async {
    if (v.isEmpty) return;
    _nutrients = Set.of(v);
    await _save();
  }

  /// Pass null to turn a reminder off. Reminders are off by default.
  Future<void> setReminder(Reminder r, int? minutes) async {
    if (minutes == null) {
      _reminders.remove(r);
    } else {
      _reminders[r] = minutes;
    }
    await _save();
  }

  /// Wipes preferences back to defaults (used by "Delete all data").
  Future<void> reset() async {
    final fresh = AppSettings.inMemory();
    _theme = fresh._theme;
    _imperial = fresh._imperial;
    _heightCm = null;
    _birthDate = null;
    _waterTargetMl = fresh._waterTargetMl;
    _servingsMl = fresh._servingsMl;
    _kcalTarget = fresh._kcalTarget;
    _proteinTarget = fresh._proteinTarget;
    _sleepTargetMin = fresh._sleepTargetMin;
    _weightTargetKg = null;
    _graceDays = fresh._graceDays;
    _dashboard = fresh._dashboard;
    _nutrients = fresh._nutrients;
    _reminders.clear();
    _onboarded = false;
    _onboardingDraft = null;
    await _save();
  }
}
