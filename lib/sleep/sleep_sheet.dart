import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/calc.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/units.dart';
import '../domain/workout_stats.dart';
import '../today/capture_sheet.dart';

/// "Log last night": one entry for the whole night, done in the morning.
Future<void> openSleepSheet(BuildContext context, AppDeps deps) async {
  final last = await deps.repo.latestOf(LogType.sleep) as SleepLog?;
  if (!context.mounted) return;
  await showCaptureSheet<void>(
    context,
    title: 'Log last night',
    builder: (_) =>
        _SleepBody(deps: deps, bed: last?.bedMinutes, wake: last?.wakeMinutes),
  );
}

Future<void> editSleep(BuildContext context, AppDeps deps, Log l) =>
    showCaptureSheet<void>(
      context,
      title: 'Edit sleep',
      builder: (_) => _SleepBody(deps: deps, editing: l as SleepLog),
    );

String clock(int minutes) {
  final m = minutes % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

class _SleepBody extends StatefulWidget {
  const _SleepBody({required this.deps, this.bed, this.wake, this.editing});
  final AppDeps deps;
  final int? bed, wake;
  final SleepLog? editing;
  @override
  State<_SleepBody> createState() => _SleepBodyState();
}

class _SleepBodyState extends State<_SleepBody> {
  late int _bed = widget.editing?.bedMinutes ?? widget.bed ?? 23 * 60;
  late int _wake = widget.editing?.wakeMinutes ?? widget.wake ?? 7 * 60;
  late int? _quality = widget.editing?.quality;
  late final _note = TextEditingController(text: widget.editing?.note ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(bool bed) async {
    final cur = bed ? _bed : _wake;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60 % 24, minute: cur % 60),
    );
    if (t != null) {
      setState(() {
        final m = t.hour * 60 + t.minute;
        if (bed) {
          _bed = m;
        } else {
          _wake = m;
        }
      });
    }
  }

  Future<void> _save() async {
    final r = widget.deps.repo;
    if (widget.editing != null) {
      await r.updateSleep(
        widget.editing!.id,
        bedMinutes: _bed,
        wakeMinutes: _wake,
        quality: _quality,
        note: _note.text,
      );
    } else {
      final wake = localToUtc(
        widget.deps.today,
        _wake,
        widget.deps.offsetMinutes,
      );
      await r.createSleep(
        bedMinutes: _bed,
        wakeMinutes: _wake,
        wake: wake,
        quality: _quality,
        note: _note.text,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _time(String label, int minutes, bool bed) => Expanded(
    child: InkWell(
      onTap: () => _pick(bed),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Eyebrow(label),
            Text(
              clock(minutes),
              style: Theme.of(context).textTheme.displayMedium,
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _time('Went to bed', _bed, true),
          _time('Woke up', _wake, false),
        ],
      ),
      const SizedBox(height: Space.s),
      Text(
        '${Units.duration(Calc.sleepMinutes(_bed, _wake))} asleep',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: Space.m),
      const Eyebrow('Quality'),
      const SizedBox(height: Space.s),
      Row(
        children: [
          for (var i = 1; i <= 5; i++) ...[
            QuickChip(
              '$i',
              selected: _quality == i,
              onTap: () => setState(() => _quality = _quality == i ? null : i),
            ),
            const SizedBox(width: Space.s),
          ],
        ],
      ),
      const SizedBox(height: Space.m),
      TextField(
        controller: _note,
        decoration: const InputDecoration(labelText: 'Note (optional)'),
      ),
      const SizedBox(height: Space.m),
      FilledButton(
        onPressed: _save,
        child: Text(widget.editing == null ? 'Save' : 'Update'),
      ),
    ],
  );
}
