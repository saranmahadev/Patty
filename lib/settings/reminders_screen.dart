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

/// Optional reminders. All off until switched on.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  String? _message;
  AppDeps get deps => widget.deps;
  ReminderService get svc => deps.reminders;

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

  Future<void> _habit(Habit h) async {
    final m = await _pick(h.reminderMinutes ?? 8 * 60);
    if (m == null) return;
    final res = await svc.setHabitReminder(h.id, m);
    if (res == ReminderResult.denied && mounted) _denied();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: deps.settings,
          builder: (context, _) {
            final on = deps.settings.reminders;
            return ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                Text(
                  'Reminders are off until you turn them on. They are plain '
                  'prompts to log, nothing else.',
                  style: t.bodyMedium,
                ),
                const SizedBox(height: Space.m),
                for (final r in Reminder.values)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_names[r]!),
                    subtitle: on[r] == null ? null : Text(clock(on[r]!)),
                    value: on[r] != null,
                    onChanged: (v) => _toggle(r, v),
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
                      style: t.bodyLarge?.copyWith(
                        color: context.tokens.danger,
                      ),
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
