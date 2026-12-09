import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/habits.dart';
import 'goal_format.dart';
import 'habit_icons.dart';

/// Create a habit, or edit [habit] without touching its history.
class NewHabitScreen extends StatefulWidget {
  const NewHabitScreen({super.key, required this.deps, this.habit});
  final AppDeps deps;
  final Habit? habit;
  @override
  State<NewHabitScreen> createState() => _NewHabitScreenState();
}

class _NewHabitScreenState extends State<NewHabitScreen> {
  late final _name = TextEditingController(text: widget.habit?.name);
  late String _icon = widget.habit?.icon ?? 'check';
  late String _category = widget.habit?.category ?? 'workout';
  late int _times = widget.habit?.timesPerWeek ?? 7;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final p = widget.deps.planner;
    final h = widget.habit;
    if (h == null) {
      await p.createHabit(
        name: name,
        icon: _icon,
        category: _category,
        timesPerWeek: _times,
        startDate: widget.deps.today,
      );
    } else {
      await p.updateHabit(h.id, name: name, icon: _icon, timesPerWeek: _times);
      await widget.deps.reminders.syncHabit(h.id);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit == null ? 'New habit' : 'Edit habit'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.gutter),
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Habit name'),
            ),
            const SizedBox(height: Space.l),
            const Eyebrow('Icon'),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final e in habitIcons.entries)
                  Semantics(
                    label: 'Icon ${e.key}',
                    selected: _icon == e.key,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() => _icon = e.key),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _icon == e.key ? x.primary : x.hairline,
                          ),
                        ),
                        child: Icon(
                          e.value,
                          color: _icon == e.key ? x.primary : x.ink2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (widget.habit == null) ...[
              const SizedBox(height: Space.l),
              const Eyebrow('Category'),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final c in trackerCategories)
                    QuickChip(
                      c.$2,
                      selected: _category == c.$1,
                      onTap: () => setState(() => _category = c.$1),
                    ),
                ],
              ),
            ],
            const SizedBox(height: Space.l),
            const Eyebrow('Frequency'),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                QuickChip(
                  'Every day',
                  selected: _times == 7,
                  onTap: () => setState(() => _times = 7),
                ),
                for (final n in [1, 2, 3, 4, 5, 6])
                  QuickChip(
                    '$n a week',
                    selected: _times == n,
                    onTap: () => setState(() => _times = n),
                  ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: _save,
              child: Text(widget.habit == null ? 'Create habit' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
