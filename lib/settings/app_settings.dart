import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/age.dart' show cleanName;
import '../health/hc_models.dart';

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

/// When one reminder fires: one to three times a day on chosen weekdays
/// (1 = Monday ... 7 = Sunday).
class ReminderPlan {
  ReminderPlan({required List<int> times, required Set<int> days})
    : times = List.unmodifiable(times),
      days = Set.unmodifiable(days);

  /// A single time on every day.
  ReminderPlan.everyDay(int minutes) : this(times: [minutes], days: allDays);

  static const allDays = {1, 2, 3, 4, 5, 6, 7};
  static const maxTimes = 3;

  final List<int> times; // minutes after midnight, sorted, unique
  final Set<int> days;

  bool get valid =>
      times.isNotEmpty &&
      times.length <= maxTimes &&
      times.every((m) => m >= 0 && m < 1440) &&
      times.toSet().length == times.length &&
      days.isNotEmpty &&
      days.every((d) => d >= 1 && d <= 7);

  ReminderPlan copyWith({List<int>? times, Set<int>? days}) =>
      ReminderPlan(times: times ?? this.times, days: days ?? this.days);

  Map<String, dynamic> toJson() => {
    'times': times,
    'days': days.toList()..sort(),
  };

  static ReminderPlan? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = (j['times'] as List?)?.map((e) => (e as num).toInt()).toList();
    final d = (j['days'] as List?)?.map((e) => (e as num).toInt()).toSet();
    if (t == null || d == null) return null;
    final p = ReminderPlan(times: (t..sort()), days: d);
    return p.valid ? p : null;
  }
}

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
  String _name = '';
  int _avatarVersion = 0;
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
  final Map<Reminder, ReminderPlan> _plans = {}; // off if absent
  int? _quietStart; // minutes after midnight; both null = off
  int? _quietEnd;
  bool _skipIfLogged = true;
  bool _widgetShowValues = true;
  Set<HcType> _hcRead = {}, _hcWrite = {};
  final Map<String, String> _hcRules = {};
  int? _hcLastSyncMs;
  final Map<Reminder, String> _skippedDay = {}; // "Not today" per reminder

  /// False on a fresh install until the setup steps are finished. Settings
  /// written before onboarding existed count as finished.
  bool get onboarded => _onboarded;

  /// Answers given so far while onboarding, as JSON (null when not started).
  String? get onboardingDraft => _onboardingDraft;
  ThemePref get theme => _theme;
  bool get imperial => _imperial;
  double? get heightCm => _heightCm;
  String? get birthDate => _birthDate;

  /// First name, empty until set.
  String get name => _name;

  /// 0 when there is no profile photo, else changes with each new photo.
  int get avatarVersion => _avatarVersion;
  bool get hasAvatar => _avatarVersion > 0;
  int get waterTargetMl => _waterTargetMl;
  List<int> get servingsMl => List.unmodifiable(_servingsMl);
  double get kcalTarget => _kcalTarget;
  double get proteinTarget => _proteinTarget;
  int get sleepTargetMin => _sleepTargetMin;
  double? get weightTargetKg => _weightTargetKg;
  int get graceDays => _graceDays;
  List<DashboardMetric> get dashboard => List.unmodifiable(_dashboard);
  Set<String> get nutrients => Set.unmodifiable(_nutrients);

  /// First time of each reminder that is on (kept for older code and files).
  Map<Reminder, int> get reminders => {
    for (final e in _plans.entries) e.key: e.value.times.first,
  };
  Map<Reminder, ReminderPlan> get reminderPlans => Map.unmodifiable(_plans);
  int? get quietStart => _quietStart;
  int? get quietEnd => _quietEnd;
  bool get skipIfLogged => _skipIfLogged;

  /// Whether the home screen widgets show today's numbers.
  bool get widgetShowValues => _widgetShowValues;

  /// Health Connect: what Patty may read and write. Everything starts off.
  Set<HcType> get hcRead => Set.unmodifiable(_hcRead);
  Set<HcType> get hcWrite => Set.unmodifiable(_hcWrite);

  /// Standing choices, keyed `<type>|<source app>`: 'accept' or 'skip'.
  Map<String, String> get hcRules => Map.unmodifiable(_hcRules);
  int? get hcLastSyncMs => _hcLastSyncMs;
  Map<Reminder, String> get skippedDay => Map.unmodifiable(_skippedDay);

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
    _name = cleanName(j['name'] as String? ?? '');
    _avatarVersion = (j['avatarVersion'] as num?)?.toInt() ?? 0;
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
    _plans.clear();
    final plans = j['reminderPlans'];
    if (plans is Map) {
      plans.forEach((k, v) {
        final r = Reminder.values.where((r) => r.name == k);
        final p = ReminderPlan.fromJson(v);
        if (r.isNotEmpty && p != null) _plans[r.first] = p;
      });
    } else {
      (j['reminders'] as Map?)?.forEach((k, v) {
        final r = Reminder.values.where((r) => r.name == k);
        if (r.isNotEmpty) {
          _plans[r.first] = ReminderPlan.everyDay((v as num).toInt());
        }
      });
    }
    _quietStart = (j['quietStart'] as num?)?.toInt();
    _quietEnd = (j['quietEnd'] as num?)?.toInt();
    if (_quietStart == null || _quietEnd == null) {
      _quietStart = null;
      _quietEnd = null;
    }
    _skipIfLogged = j['skipIfLogged'] as bool? ?? true;
    _widgetShowValues = j['widgetShowValues'] as bool? ?? true;
    Set<HcType> hcSet(Object? v) => {
      for (final e in (v as List?) ?? const [])
        ...HcType.values.where((t) => t.name == e),
    };
    _hcRead = hcSet(j['hcRead']);
    _hcWrite = hcSet(j['hcWrite']);
    _hcRules.clear();
    (j['hcRules'] as Map?)?.forEach((k, v) {
      if (k is String && v is String) _hcRules[k] = v;
    });
    _hcLastSyncMs = (j['hcLastSyncMs'] as num?)?.toInt();
    _skippedDay.clear();
    (j['skippedDay'] as Map?)?.forEach((k, v) {
      final r = Reminder.values.where((r) => r.name == k);
      if (r.isNotEmpty && v is String) _skippedDay[r.first] = v;
    });
  }

  Map<String, dynamic> toJson() => {
    'onboarded': _onboarded,
    'onboardingDraft': _onboardingDraft,
    'theme': _theme.name,
    'imperial': _imperial,
    'heightCm': _heightCm,
    'birthDate': _birthDate,
    'name': _name,
    'avatarVersion': _avatarVersion,
    'waterTargetMl': _waterTargetMl,
    'servingsMl': _servingsMl,
    'kcalTarget': _kcalTarget,
    'proteinTarget': _proteinTarget,
    'sleepTargetMin': _sleepTargetMin,
    'weightTargetKg': _weightTargetKg,
    'graceDays': _graceDays,
    'dashboard': _dashboard.map((e) => e.name).toList(),
    'nutrients': _nutrients.toList(),
    'reminders': {for (final e in reminders.entries) e.key.name: e.value},
    'reminderPlans': {
      for (final e in _plans.entries) e.key.name: e.value.toJson(),
    },
    'quietStart': _quietStart,
    'quietEnd': _quietEnd,
    'skipIfLogged': _skipIfLogged,
    'widgetShowValues': _widgetShowValues,
    'hcRead': _hcRead.map((e) => e.name).toList(),
    'hcWrite': _hcWrite.map((e) => e.name).toList(),
    'hcRules': _hcRules,
    'hcLastSyncMs': _hcLastSyncMs,
    'skippedDay': {for (final e in _skippedDay.entries) e.key.name: e.value},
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

  Future<void> setName(String v) async {
    _name = cleanName(v);
    await _save();
  }

  Future<void> setAvatarVersion(int v) async {
    _avatarVersion = v < 0 ? 0 : v;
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

  Future<void> setWidgetShowValues(bool v) async {
    _widgetShowValues = v;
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
      _plans.remove(r);
      _skippedDay.remove(r);
    } else {
      final days = _plans[r]?.days ?? ReminderPlan.allDays;
      _plans[r] = ReminderPlan(times: [minutes], days: days);
    }
    await _save();
  }

  /// Sets all times and weekdays of one reminder; null turns it off.
  /// Throws [ArgumentError] unless there are one to three times and at
  /// least one weekday.
  Future<void> setReminderPlan(Reminder r, ReminderPlan? plan) async {
    if (plan == null) return setReminder(r, null);
    final sorted = ReminderPlan(
      times: [...plan.times]..sort(),
      days: plan.days,
    );
    if (!sorted.valid) {
      throw ArgumentError('A reminder needs 1 to 3 times and 1 or more days');
    }
    _plans[r] = sorted;
    await _save();
  }

  /// Quiet hours silence reminders between [start] and [end] (may cross
  /// midnight). Pass null for both to turn them off.
  Future<void> setQuietHours(int? start, int? end) async {
    if ((start == null) != (end == null)) {
      throw ArgumentError('Set both quiet-hour times or neither');
    }
    _quietStart = start;
    _quietEnd = end;
    await _save();
  }

  Future<void> setHcRead(Set<HcType> v) async {
    _hcRead = {...v};
    await _save();
  }

  Future<void> setHcWrite(Set<HcType> v) async {
    _hcWrite = {...v};
    await _save();
  }

  /// Sets a standing choice ('accept' or 'skip'); null clears it.
  Future<void> setHcRule(String key, String? v) async {
    if (v == null) {
      _hcRules.remove(key);
    } else {
      _hcRules[key] = v;
    }
    await _save();
  }

  Future<void> setHcLastSync(int? ms) async {
    _hcLastSyncMs = ms;
    await _save();
  }

  Future<void> setSkipIfLogged(bool v) async {
    _skipIfLogged = v;
    await _save();
  }

  /// Remembers "Not today" for [r] on [day] (null clears it).
  Future<void> setSkippedDay(Reminder r, String? day) async {
    if (day == null) {
      _skippedDay.remove(r);
    } else {
      _skippedDay[r] = day;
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
    _name = '';
    _avatarVersion = 0;
    _waterTargetMl = fresh._waterTargetMl;
    _servingsMl = fresh._servingsMl;
    _kcalTarget = fresh._kcalTarget;
    _proteinTarget = fresh._proteinTarget;
    _sleepTargetMin = fresh._sleepTargetMin;
    _weightTargetKg = null;
    _graceDays = fresh._graceDays;
    _dashboard = fresh._dashboard;
    _nutrients = fresh._nutrients;
    _plans.clear();
    _quietStart = null;
    _quietEnd = null;
    _skipIfLogged = true;
    _widgetShowValues = true;
    _skippedDay.clear();
    _hcRead = {};
    _hcWrite = {};
    _hcRules.clear();
    _hcLastSyncMs = null;
    _onboarded = false;
    _onboardingDraft = null;
    await _save();
  }
}
