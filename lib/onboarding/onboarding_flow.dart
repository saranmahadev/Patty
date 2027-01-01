import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../backup/backup_service.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/units.dart';
import '../settings/app_settings.dart';
import '../settings/profile_widgets.dart';
import 'onboarding_draft.dart';
import 'onboarding_service.dart';

/// The first-run setup: a step process that cannot be skipped. Answers are
/// kept as a draft (so closing the app resumes), and nothing touches the
/// database until Finish. With [rerun] it opens from Settings, prefilled.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.deps, this.rerun = false});
  final AppDeps deps;
  final bool rerun;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

const _lastStep = 8;

class _OnboardingFlowState extends State<OnboardingFlow> {
  late OnboardingDraft _d;
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _target = TextEditingController();
  final _kcal = TextEditingController();
  final _name = TextEditingController();
  Uint8List? _avatar; // kept in memory until Finish
  bool _avatarChanged = false;
  bool _busy = false;
  bool _own = false;
  bool _exempt = false;
  String? _message;

  AppDeps get deps => widget.deps;
  int get _first => widget.rerun ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _d = widget.rerun
        ? _fromSettings()
        : OnboardingDraft.decode(deps.settings.onboardingDraft);
    if (_d.step < _first || _d.step > _lastStep) _d.step = _first;
    _fill();
    if (widget.rerun && deps.settings.hasAvatar) {
      deps.photos.readAvatar(thumb: false).then((b) {
        if (mounted && b != null) setState(() => _avatar = b);
      });
    }
    _back;
    _refreshBattery();
  }

  // The person decides in the phone's settings and comes back.
  late final _back = AppLifecycleListener(onResume: _refreshBattery);

  Future<void> _refreshBattery() async {
    final v = await deps.battery.isExempt();
    if (mounted) setState(() => _exempt = v);
  }

  OnboardingDraft _fromSettings() {
    final s = deps.settings;
    return OnboardingDraft(
      step: 1,
      name: s.name,
      birthDate: s.birthDate,
      imperial: s.imperial,
      heightCm: s.heightCm,
      weightKg: null,
      targetKg: s.weightTargetKg,
      tracks: s.dashboard.toSet(),
      waterMl: s.waterTargetMl,
      kcal: s.kcalTarget,
      reminders: s.reminders,
    );
  }

  @override
  void dispose() {
    _back.dispose();
    _height.dispose();
    _weight.dispose();
    _target.dispose();
    _kcal.dispose();
    _name.dispose();
    super.dispose();
  }

  String _show(double? kg, {bool length = false}) => kg == null
      ? ''
      : Units.num1(
          length
              ? Units.cmToDisplay(kg, imperial: _d.imperial)
              : Units.kgToDisplay(kg, imperial: _d.imperial),
        );

  void _fill() {
    _name.text = _d.name;
    _height.text = _show(_d.heightCm, length: true);
    _weight.text = _show(_d.weightKg);
    _target.text = _show(_d.targetKg);
    _kcal.text = _d.kcal == null ? '' : Units.num1(_d.kcal!);
    _own = _d.kcal != null && !_kcalPresets.contains(_d.kcal!.round());
  }

  static const _kcalPresets = [1600, 1800, 2000, 2200];
  static const _waterPresets = [1500, 2000, 2500, 3000];

  double? _parse(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

  void _save() {
    if (!widget.rerun) {
      deps.settings.setOnboardingDraft(_d.encode());
    }
  }

  void _go(int step) {
    setState(() {
      _d.step = step.clamp(_first, _lastStep);
      _message = null;
    });
    _save();
  }

  bool get _canContinue => switch (_d.step) {
    1 => _d.youValid(deps.today),
    2 => _d.aboutValid,
    3 => _d.aimValid,
    _ => true,
  };

  void _update(VoidCallback f) {
    setState(f);
    _save();
  }

  // ---- restore -----------------------------------------------------------

  Future<String?> _askPassphrase() => showDialog<String>(
    context: context,
    builder: (ctx) {
      final c = TextEditingController();
      return AlertDialog(
        title: const Text('Passphrase'),
        content: TextField(
          controller: c,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Backup passphrase'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Open'),
          ),
        ],
      );
    },
  );

  Future<void> _restore() async {
    final Uint8List? bytes = await deps.io.pickFile();
    if (bytes == null || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? pass;
    String? error;
    while (true) {
      try {
        final r = await deps.backup.restoreBytes(bytes, passphrase: pass);
        if (r.settings != null) await deps.settings.restoreFrom(r.settings!);
        await deps.settings.setOnboarded(true);
        await deps.reminders.syncAll();
        return;
      } on BackupException catch (e) {
        if (e.kind != BackupError.needsPassphrase &&
            e.kind != BackupError.wrongPassphrase) {
          error = e.message;
          break;
        }
        if (!mounted) return;
        pass = await _askPassphrase();
        if (pass == null) {
          error = e.message;
          break;
        }
      }
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = error;
      });
    }
  }

  // ---- reminders ---------------------------------------------------------

  Future<void> _toggleReminder(Reminder r, bool on) async {
    if (!on) {
      _update(() => _d.reminders.remove(r));
      return;
    }
    final ok = await deps.reminders.requestPermission();
    if (!mounted) return;
    if (!ok) {
      setState(
        () => _message =
            'Android notifications are blocked for Patty, so reminders stay '
            'off. You can allow them in system settings.',
      );
      return;
    }
    final exempt = await deps.battery.isExempt();
    if (!mounted) return;
    setState(() => _exempt = exempt);
    _update(() {
      _message = null;
      _d.reminders[r] = OnboardingService.defaultTimes[r]!;
    });
  }

  Future<void> _allowBackground() async {
    await deps.battery.openBatterySettings();
    await _refreshBattery();
  }

  Future<void> _pickTime(Reminder r) async {
    final cur = _d.reminders[r] ?? 0;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
    );
    if (t != null) _update(() => _d.reminders[r] = t.hour * 60 + t.minute);
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    await OnboardingService(deps)
        .finish(_d, avatar: _avatarChanged ? _avatar : null);
    if (!mounted) return;
    if (widget.rerun) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  // ---- building ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final step = _d.step;
    final last = step == _lastStep;
    final welcome = step == 0;
    return Scaffold(
      appBar: widget.rerun ? AppBar(title: const Text('Set up again')) : null,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Space.gutter,
                  Space.l,
                  Space.gutter,
                  Space.l,
                ),
                children: [
                  if (!welcome) ...[
                    Eyebrow('Step $step of $_lastStep'),
                    const SizedBox(height: Space.s),
                  ],
                  ..._body(context),
                  if (_message != null) ...[
                    const SizedBox(height: Space.m),
                    Text(
                      _message!,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: x.danger),
                    ),
                  ],
                ],
              ),
            ),
            const Hairline(),
            Padding(
              padding: const EdgeInsets.all(Space.gutter),
              child: Row(
                children: [
                  if (step > _first)
                    TextButton(
                      onPressed: _busy ? null : () => _go(step - 1),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _busy || !_canContinue
                        ? null
                        : (last ? _finish : () => _go(step + 1)),
                    child: Text(
                      last
                          ? 'Finish'
                          : welcome
                          ? 'Get started'
                          : 'Continue',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) => switch (_d.step) {
    0 => _welcome(context),
    1 => _you(context),
    2 => _about(context),
    3 => _aim(context),
    4 => _track(context),
    5 => _targets(context),
    6 => _starter(context),
    7 => _reminders(context),
    _ => _ready(context),
  };

  Widget _title(BuildContext context, String t, [String? sub]) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(t, style: Theme.of(context).textTheme.headlineMedium),
      if (sub != null) ...[
        const SizedBox(height: Space.s),
        Text(
          sub,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: context.tokens.ink2),
        ),
      ],
      const SizedBox(height: Space.l),
    ],
  );

  List<Widget> _welcome(BuildContext context) => [
    const SizedBox(height: Space.xl),
    const Eyebrow('Patty'),
    const SizedBox(height: Space.s),
    Text(
      'Log. Track. Improve.',
      style: Theme.of(context).textTheme.displaySmall,
    ),
    const SizedBox(height: Space.l),
    Text(
      'Six parts of your health in one private record: body, nutrition, '
      'water, sleep, activity and mood.',
      style: Theme.of(context).textTheme.bodyLarge,
    ),
    const SizedBox(height: Space.l),
    const Hairline(),
    const SizedBox(height: Space.m),
    Text(
      'Everything stays on this phone. No account, no cloud, no ads, no '
      'tracking. Setup takes about a minute.',
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.tokens.ink2),
    ),
    if (!widget.rerun) ...[
      const SizedBox(height: Space.l),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _busy ? null : _restore,
          child: const Text('I already have a backup'),
        ),
      ),
    ],
  ];

  Future<void> _pickPhoto() async {
    final edit = await chooseAvatar(
      context,
      picker: deps.picker,
      hasPhoto: _avatar != null,
    );
    if (edit == null || !mounted) return;
    setState(() {
      _avatar = edit.remove ? null : edit.bytes;
      _avatarChanged = true;
    });
  }

  Future<void> _pickBirth() async {
    final v = await pickBirthDate(
      context,
      initial: _d.birthDate,
      today: deps.today,
    );
    if (v != null && mounted) _update(() => _d.birthDate = v);
  }

  List<Widget> _you(BuildContext context) => [
    _title(
      context,
      'About you',
      'Your name and birthday stay on this phone. The photo is optional.',
    ),
    Center(
      child: GestureDetector(
        key: const Key('onb-photo'),
        onTap: _pickPhoto,
        child: AvatarCircle(bytes: _avatar, name: _d.name, size: 96),
      ),
    ),
    Center(
      child: TextButton(
        onPressed: _pickPhoto,
        child: Text(_avatar == null ? 'Add a photo' : 'Change photo'),
      ),
    ),
    const SizedBox(height: Space.m),
    TextField(
      key: const Key('onb-name'),
      controller: _name,
      textCapitalization: TextCapitalization.words,
      maxLength: 40,
      decoration: const InputDecoration(labelText: 'First name'),
      onChanged: (v) => _update(() => _d.name = v),
    ),
    const SizedBox(height: Space.m),
    PattyRow(
      key: const Key('onb-dob'),
      title: 'Date of birth',
      trailing: Text(_d.birthDate ?? 'Choose'),
      onTap: _pickBirth,
    ),
  ];

  List<Widget> _about(BuildContext context) => [
    _title(
      context,
      'Your body',
      'Used for BMI and to show the right units. You can change it later.',
    ),
    const Eyebrow('Units'),
    const SizedBox(height: Space.s),
    Wrap(
      spacing: Space.s,
      children: [
        QuickChip('Metric', selected: !_d.imperial, onTap: () => _unit(false)),
        QuickChip('Imperial', selected: _d.imperial, onTap: () => _unit(true)),
      ],
    ),
    const SizedBox(height: Space.l),
    _field(
      const Key('onb-height'),
      _height,
      'Height (${Units.lengthUnit(_d.imperial)})',
      (v) => _update(
        () => _d.heightCm = v == null
            ? null
            : Units.displayToCm(v, imperial: _d.imperial),
      ),
    ),
    const SizedBox(height: Space.m),
    _field(
      const Key('onb-weight'),
      _weight,
      'Current weight (${Units.weightUnit(_d.imperial)})',
      (v) => _update(
        () => _d.weightKg = v == null
            ? null
            : Units.displayToKg(v, imperial: _d.imperial),
      ),
    ),
    const SizedBox(height: Space.m),
    Text(
      'Your weight becomes your first log, so Today starts with a number.',
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.tokens.ink3),
    ),
  ];

  void _unit(bool imperial) {
    setState(() {
      _d.imperial = imperial;
      _fill();
    });
    _save();
  }

  Widget _field(
    Key key,
    TextEditingController c,
    String label,
    void Function(double?) onValue,
  ) => TextField(
    key: key,
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    onChanged: (t) => onValue(_parse(t)),
  );

  List<Widget> _aim(BuildContext context) => [
    _title(
      context,
      'Your aim',
      'This decides the first goal. Choose "Just track" if you only want a '
          'record.',
    ),
    Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final a in [
          (Aim.lose, 'Lose weight'),
          (Aim.maintain, 'Maintain'),
          (Aim.gain, 'Gain weight'),
          (Aim.track, 'Just track'),
        ])
          QuickChip(
            a.$2,
            selected: _d.aim == a.$1,
            onTap: () => _update(() => _d.aim = a.$1),
          ),
      ],
    ),
    if (_d.aim == Aim.lose || _d.aim == Aim.gain) ...[
      const SizedBox(height: Space.l),
      _field(
        const Key('onb-target'),
        _target,
        'Target weight (${Units.weightUnit(_d.imperial)})',
        (v) => _update(
          () => _d.targetKg = v == null
              ? null
              : Units.displayToKg(v, imperial: _d.imperial),
        ),
      ),
      const SizedBox(height: Space.s),
      Text(
        _d.aim == Aim.lose
            ? 'Must be below your current weight.'
            : 'Must be above your current weight.',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.tokens.ink3),
      ),
    ],
  ];

  static const _trackLabels = {
    DashboardMetric.water: 'Water',
    DashboardMetric.calories: 'Calories',
    DashboardMetric.sleep: 'Sleep',
    DashboardMetric.activity: 'Activity',
    DashboardMetric.weight: 'Weight',
    DashboardMetric.mood: 'Mood',
  };

  List<Widget> _track(BuildContext context) => [
    _title(
      context,
      'What to track',
      'These appear on Today. Everything stays available; you can change '
          'this any time.',
    ),
    Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final e in _trackLabels.entries)
          QuickChip(
            e.value,
            selected: _d.tracks.contains(e.key),
            onTap: () => _update(() {
              if (_d.tracks.contains(e.key)) {
                if (_d.tracks.length > 1) _d.tracks.remove(e.key);
              } else {
                _d.tracks.add(e.key);
              }
            }),
          ),
      ],
    ),
  ];

  List<Widget> _targets(BuildContext context) => [
    _title(
      context,
      'Targets',
      'Pick a number to aim at. Patty does not suggest one; you can change '
          'it any time in Settings.',
    ),
    const Eyebrow('Daily water'),
    const SizedBox(height: Space.s),
    Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final ml in _waterPresets)
          QuickChip(
            Units.waterText(ml, imperial: _d.imperial),
            selected: _d.waterMl == ml,
            onTap: () => _update(() => _d.waterMl = ml),
          ),
      ],
    ),
    if (_d.tracks.contains(DashboardMetric.calories)) ...[
      const SizedBox(height: Space.l),
      const Eyebrow('Daily calories'),
      const SizedBox(height: Space.s),
      Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final k in _kcalPresets)
            QuickChip(
              '$k kcal',
              selected: !_own && _d.kcal?.round() == k,
              onTap: () => setState(() {
                _own = false;
                _d.kcal = k.toDouble();
                _kcal.text = '$k';
                _save();
              }),
            ),
          QuickChip(
            'My own',
            selected: _own,
            onTap: () => setState(() => _own = true),
          ),
        ],
      ),
      if (_own) ...[
        const SizedBox(height: Space.m),
        _field(
          const Key('onb-kcal'),
          _kcal,
          'Calories per day',
          (v) => _update(() => _d.kcal = v != null && v > 0 ? v : null),
        ),
      ],
    ],
  ];

  List<Widget> _starter(BuildContext context) {
    final items = startersFor(_d.tracks);
    // Pre-tick everything the first time this step is shown.
    if (_d.starters.isEmpty && !_ticked) {
      _ticked = true;
      _d.starters = {for (final s in items) s.id};
    }
    Widget tile(Starter s) => CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(s.label),
      value: _d.starters.contains(s.id),
      onChanged: (v) => _update(() {
        if (v ?? false) {
          _d.starters.add(s.id);
        } else {
          _d.starters.remove(s.id);
        }
      }),
    );
    return [
      _title(
        context,
        'Starter pack',
        'A few habits and goals to begin with, matched to what you track. '
            'Untick anything you do not want.',
      ),
      const Eyebrow('Habits'),
      for (final s in items.where((s) => !s.goal)) tile(s),
      const SizedBox(height: Space.m),
      const Eyebrow('Goals'),
      for (final s in items.where((s) => s.goal)) tile(s),
    ];
  }

  bool _ticked = false;

  String _time(int m) {
    final h = m ~/ 60, mm = (m % 60).toString().padLeft(2, '0');
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:$mm ${h < 12 ? 'AM' : 'PM'}';
  }

  List<Widget> _reminders(BuildContext context) {
    const names = {
      Reminder.weight: 'Weight',
      Reminder.water: 'Water',
      Reminder.meals: 'Meals',
      Reminder.sleep: 'Sleep',
      Reminder.mood: 'Mood',
    };
    final any = _d.reminders.isNotEmpty;
    return [
      _title(
        context,
        'Reminders',
        'Optional. Plain nudges to log, never praise or pressure. '
            'Off unless you choose them.',
      ),
      Wrap(
        spacing: Space.s,
        children: [
          QuickChip(
            'No reminders',
            selected: !any,
            onTap: () => _update(() {
              _d.reminders.clear();
              _message = null;
            }),
          ),
        ],
      ),
      const SizedBox(height: Space.m),
      for (final e in names.entries)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(e.value),
          subtitle: _d.reminders[e.key] == null
              ? null
              : Text(_time(_d.reminders[e.key]!)),
          secondary: _d.reminders[e.key] == null
              ? null
              : IconButton(
                  tooltip: 'Change time',
                  icon: const Icon(Icons.schedule),
                  onPressed: () => _pickTime(e.key),
                ),
          value: _d.reminders[e.key] != null,
          onChanged: (v) => _toggleReminder(e.key, v),
        ),
      if (any) ...[
        const SizedBox(height: Space.m),
        const Hairline(),
        PattyRow(
          title: 'Keep reminders reliable',
          subtitle: _exempt
              ? 'Allowed. Patty can run in the background.'
              : 'Not allowed yet. Some phones delay reminders to save '
                    'battery. Find Patty in the list and choose '
                    '“Don’t optimise”.',
          trailing: _exempt
              ? null
              : TextButton(
                  onPressed: _allowBackground,
                  child: const Text('Open settings'),
                ),
        ),
      ],
    ];
  }

  List<Widget> _ready(BuildContext context) {
    final imp = _d.imperial;
    final lines = <String>[
      if (_d.heightCm != null)
        'Height ${Units.num1(Units.cmToDisplay(_d.heightCm!, imperial: imp))} '
            '${Units.lengthUnit(imp)}',
      if (_d.weightKg != null)
        'Weight ${Units.num1(Units.kgToDisplay(_d.weightKg!, imperial: imp))} '
            '${Units.weightUnit(imp)} (your first log)',
      switch (_d.aim) {
        Aim.lose || Aim.gain when _d.targetKg != null =>
          'Goal: reach ${Units.num1(Units.kgToDisplay(_d.targetKg!, imperial: imp))} '
              '${Units.weightUnit(imp)}',
        Aim.maintain => 'Aim: maintain',
        _ => 'Aim: just track',
      },
      'On Today: ${[for (final e in _trackLabels.entries)
        if (_d.tracks.contains(e.key)) e.value].join(', ')}',
      'Starter pack: ${_d.starters.length} habits and goals',
      _d.reminders.isEmpty
          ? 'Reminders: none'
          : 'Reminders: ${_d.reminders.length}',
    ];
    return [
      _title(
        context,
        'Ready',
        'Here is what Patty will set up. Everything can be changed later.',
      ),
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Text(l, style: Theme.of(context).textTheme.bodyLarge),
        ),
    ];
  }
}
