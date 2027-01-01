import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import '../reminders/reminder_service.dart';
import 'app_settings.dart';
import 'settings_widgets.dart';

const _names = {
  Reminder.weight: 'Morning weight',
  Reminder.water: 'Water',
  Reminder.meals: 'Meals',
  Reminder.sleep: 'Sleep',
  Reminder.mood: 'Mood',
};

const _defaults = {
  Reminder.weight: 7 * 60 + 30,
  Reminder.water: 10 * 60,
  Reminder.meals: 12 * 60 + 30,
  Reminder.sleep: 8 * 60,
  Reminder.mood: 21 * 60,
};

const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Optional reminders. All off until switched on.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  String? _message;
  bool _exempt = true;
  AppDeps get deps => widget.deps;
  ReminderService get svc => deps.reminders;
  AppSettings get settings => deps.settings;

  // The person decides in the phone's settings and comes back.
  late final _back = AppLifecycleListener(onResume: _refreshBattery);

  @override
  void initState() {
    super.initState();
    _back;
    _refreshBattery();
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  Future<void> _refreshBattery() async {
    final v = await deps.battery.isExempt();
    if (mounted) setState(() => _exempt = v);
  }

  Future<int?> _pick(int initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  void _denied() => setState(
    () => _message =
        'Notifications are not allowed for Patty, so the reminder stays '
        'off. You can allow them in the phone settings.',
  );

  Future<void> _toggle(Reminder r, bool on) async {
    if (!on) {
      await svc.disable(r);
      return;
    }
    final m = await _pick(_defaults[r]!);
    if (m == null) return;
    final res = await svc.enable(r, m);
    if (res == ReminderResult.denied && mounted) _denied();
  }

  Future<void> _editTime(Reminder r, int index) async {
    final plan = settings.reminderPlans[r]!;
    final m = await _pick(plan.times[index]);
    if (m == null || plan.times.contains(m)) return;
    final times = [...plan.times]..[index] = m;
    await svc.setPlan(r, plan.copyWith(times: times..sort()));
  }

  Future<void> _addTime(Reminder r) async {
    final plan = settings.reminderPlans[r]!;
    final last = plan.times.last;
    final m = await _pick((last + 4 * 60) % 1440);
    if (m == null || plan.times.contains(m)) return;
    await svc.setPlan(r, plan.copyWith(times: [...plan.times, m]..sort()));
  }

  Future<void> _removeTime(Reminder r, int index) async {
    final plan = settings.reminderPlans[r]!;
    if (plan.times.length < 2) return;
    final times = [...plan.times]..removeAt(index);
    await svc.setPlan(r, plan.copyWith(times: times));
  }

  Future<void> _toggleDay(Reminder r, int day) async {
    final plan = settings.reminderPlans[r]!;
    final days = {...plan.days};
    if (days.contains(day)) {
      if (days.length < 2) return;
      days.remove(day);
    } else {
      days.add(day);
    }
    await svc.setPlan(r, plan.copyWith(days: days));
  }

  Future<void> _quiet() async {
    final start = await _pick(settings.quietStart ?? 22 * 60);
    if (start == null || !mounted) return;
    final end = await _pick(settings.quietEnd ?? 7 * 60);
    if (end == null) return;
    await settings.setQuietHours(start, end);
    await svc.replan();
  }

  Future<void> _habit(Habit h) async {
    final m = await _pick(h.reminderMinutes ?? 8 * 60);
    if (m == null) return;
    final res = await svc.setHabitReminder(h.id, m);
    if (res == ReminderResult.denied && mounted) _denied();
  }

  Future<void> _allow() async {
    await deps.battery.openBatterySettings();
    await _refreshBattery();
  }

  Future<void> _test() async {
    final ok = await svc.sendTest();
    if (!mounted) return;
    if (ok) {
      setState(
        () => _message =
            'A test reminder is coming in a minute. If it does not arrive, '
            'allow background running below.',
      );
    } else {
      _denied();
    }
  }

  Widget _plan(BuildContext context, Reminder r, ReminderPlan plan) {
    final x = context.tokens;
    final t = Theme.of(context).textTheme;
    final qs = settings.quietStart, qe = settings.quietEnd;
    final silenced = [
      if (qs != null && qe != null)
        for (final m in plan.times)
          if (ReminderService.inQuiet(m, qs, qe)) clock(m),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < plan.times.length; i++) ...[
                QuickChip(clock(plan.times[i]), onTap: () => _editTime(r, i)),
                if (plan.times.length > 1)
                  IconButton(
                    tooltip: 'Remove ${clock(plan.times[i])}',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _removeTime(r, i),
                  ),
              ],
              if (plan.times.length < ReminderPlan.maxTimes)
                QuickChip('+ Add time', onTap: () => _addTime(r)),
            ],
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (var d = 1; d <= 7; d++)
                QuickChip(
                  _dayNames[d - 1],
                  key: Key('day-${r.name}-$d'),
                  selected: plan.days.contains(d),
                  onTap: () => _toggleDay(r, d),
                ),
            ],
          ),
          if (silenced.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            Text(
              'Silenced by quiet hours: ${silenced.join(', ')}',
              style: t.bodySmall?.copyWith(color: x.ink3),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final x = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final plans = settings.reminderPlans;
            final qs = settings.quietStart, qe = settings.quietEnd;
            return ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                Text(
                  'Reminders are off until you turn them on. They are plain '
                  'prompts to log, nothing else.',
                  style: t.bodyMedium,
                ),
                if (plans.isNotEmpty && !_exempt) ...[
                  const SizedBox(height: Space.m),
                  Text(
                    'Reminders may be late: Android is limiting Patty in the '
                    'background. See Reliability below.',
                    style: t.bodyMedium?.copyWith(color: x.danger),
                  ),
                ],
                const SizedBox(height: Space.m),
                for (final r in Reminder.values) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_names[r]!),
                    value: plans[r] != null,
                    onChanged: (v) => _toggle(r, v),
                  ),
                  if (plans[r] != null) _plan(context, r, plans[r]!),
                ],
                const SectionTitle('Quiet hours'),
                PattyRow(
                  title: 'Quiet hours',
                  subtitle: 'No reminders between these times',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        qs == null || qe == null
                            ? 'Not set'
                            : '${clock(qs)} to ${clock(qe)}',
                      ),
                      if (qs != null)
                        IconButton(
                          tooltip: 'Clear quiet hours',
                          icon: const Icon(Icons.close),
                          onPressed: () async {
                            await settings.setQuietHours(null, null);
                            await svc.replan();
                          },
                        ),
                    ],
                  ),
                  onTap: _quiet,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Skip when already logged'),
                  subtitle: const Text(
                    'No reminder today once you have logged that tracker',
                  ),
                  value: settings.skipIfLogged,
                  onChanged: (v) async {
                    await settings.setSkipIfLogged(v);
                    await svc.replan();
                  },
                ),
                const SectionTitle('Reliability'),
                PattyRow(
                  title: 'Keep reminders reliable',
                  subtitle: _exempt
                      ? 'Allowed. Patty can run in the background.'
                      : 'Not allowed yet. Some phones delay reminders to '
                            'save battery. Find Patty in the list and '
                            'choose “Don’t optimise”.',
                  trailing: _exempt
                      ? null
                      : TextButton(
                          onPressed: _allow,
                          child: const Text('Open settings'),
                        ),
                ),
                PattyRow(
                  title: "Open Patty's phone settings",
                  subtitle:
                      'Some phones (Xiaomi, Oppo, Vivo, Samsung, OnePlus) '
                      'also have an auto-start or sleeping-apps list. Allow '
                      'Patty there.',
                  trailing: Icon(Icons.chevron_right, color: x.ink3),
                  onTap: deps.battery.openAppSettings,
                ),
                PattyRow(
                  title: 'Send a test reminder',
                  subtitle: 'Arrives in about a minute',
                  trailing: Icon(Icons.chevron_right, color: x.ink3),
                  onTap: _test,
                ),
                const SectionTitle('Habits'),
                StreamBuilder<List<Habit>>(
                  stream: deps.planner.watchHabits(),
                  builder: (context, snap) {
                    final hs = snap.data ?? const <Habit>[];
                    if (hs.isEmpty) {
                      return Text('No habits yet.', style: t.bodyMedium);
                    }
                    return Column(
                      children: [
                        for (final h in hs)
                          PattyRow(
                            title: h.name,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  h.reminderMinutes == null
                                      ? 'Off'
                                      : clock(h.reminderMinutes!),
                                ),
                                if (h.reminderMinutes != null)
                                  IconButton(
                                    tooltip: 'Turn off reminder for ${h.name}',
                                    icon: const Icon(Icons.close),
                                    onPressed: () =>
                                        svc.setHabitReminder(h.id, null),
                                  ),
                              ],
                            ),
                            onTap: () => _habit(h),
                          ),
                      ],
                    );
                  },
                ),
                if (_message != null) ...[
                  const SizedBox(height: Space.l),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _message!,
                      style: t.bodyLarge?.copyWith(color: x.danger),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
