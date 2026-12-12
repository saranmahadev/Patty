import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../domain/summary.dart';
import 'hc_models.dart';
import 'health_sync.dart';

const _typeNames = {
  HcType.weight: 'Weight and body fat',
  HcType.water: 'Water',
  HcType.sleep: 'Sleep',
  HcType.workout: 'Workouts',
  HcType.food: 'Food',
};

/// A log-shaped preview of a record, so it reads like the rest of the app.
Log previewOf(HcRecord r, int offsetMinutes) {
  final at = r.start;
  switch (r.type) {
    case HcType.weight:
      return WeightLog(
        id: r.externalId,
        createdAt: at,
        tzOffsetMinutes: offsetMinutes,
        kg: r.kg ?? 0,
        bodyFatPct: r.bodyFatPct,
      );
    case HcType.water:
      return WaterLog(
        id: r.externalId,
        createdAt: at,
        tzOffsetMinutes: offsetMinutes,
        ml: r.ml ?? 0,
      );
    case HcType.sleep:
      final bed = r.start.add(Duration(minutes: offsetMinutes));
      final wake = r.end.add(Duration(minutes: offsetMinutes));
      return SleepLog(
        id: r.externalId,
        createdAt: r.end,
        tzOffsetMinutes: offsetMinutes,
        bedMinutes: bed.hour * 60 + bed.minute,
        wakeMinutes: wake.hour * 60 + wake.minute,
      );
    case HcType.workout:
      return WorkoutLog(
        id: r.externalId,
        createdAt: at,
        tzOffsetMinutes: offsetMinutes,
        kind: r.kind ?? WorkoutKind.other,
        name: r.name,
        durationMin: r.end.difference(r.start).inMinutes,
        distanceKm: r.distanceKm,
      );
    case HcType.food:
      return FoodLog(
        id: r.externalId,
        createdAt: at,
        tzOffsetMinutes: offsetMinutes,
        meal: r.meal ?? MealType.snack,
        name: r.name ?? 'Food',
        grams: 1,
        nutrition: r.nutrition ?? Nutrition.zero,
      );
  }
}

/// Settings for Health Connect: what is read and written, when it last
/// synced, standing choices and disconnect. Everything is off by default.
class HealthConnectScreen extends StatefulWidget {
  const HealthConnectScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<HealthConnectScreen> createState() => _HealthConnectScreenState();
}

class _HealthConnectScreenState extends State<HealthConnectScreen> {
  HcAvailability? _avail;
  String? _message;
  bool _busy = false;

  AppDeps get deps => widget.deps;

  @override
  void initState() {
    super.initState();
    deps.health.store.availability().then((a) {
      if (mounted) setState(() => _avail = a);
    });
  }

  Future<void> _set(HcType t, {required bool write, required bool on}) async {
    final s = deps.settings;
    final read = {...s.hcRead}, wr = {...s.hcWrite};
    final target = write ? wr : read;
    on ? target.add(t) : target.remove(t);
    await _apply(read, wr, ask: on);
  }

  /// All data types in one direction at once.
  Future<void> _setAll({required bool write, required bool on}) async {
    final s = deps.settings;
    final read = {...s.hcRead}, wr = {...s.hcWrite};
    final all = HcType.values.toSet();
    if (write) {
      wr
        ..clear()
        ..addAll(on ? all : <HcType>{});
    } else {
      read
        ..clear()
        ..addAll(on ? all : <HcType>{});
    }
    await _apply(read, wr, ask: on);
  }

  Future<void> _apply(
    Set<HcType> read,
    Set<HcType> wr, {
    required bool ask,
  }) async {
    final s = deps.settings;
    if (ask) {
      final ok = await deps.health.store.requestPermissions(read, wr);
      if (!ok) {
        if (mounted) {
          setState(
            () => _message =
                'Health Connect did not allow that, so it stays off. You can '
                'allow it in the Health Connect app.',
          );
        }
        return;
      }
    }
    setState(() => _message = null);
    await s.setHcRead(read);
    await s.setHcWrite(wr);
    if (ask) {
      deps.health.start();
      await _sync();
    }
  }

  Future<void> _sync() async {
    setState(() => _busy = true);
    try {
      await deps.health.syncNow();
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Health Connect could not be reached.');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _disconnect() async {
    final keep = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect Health Connect?'),
        content: const Text(
          'Patty stops reading and writing. Your own logs are never touched. '
          'What should happen to logs that came from Health Connect?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Remove them'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keep them'),
          ),
        ],
      ),
    );
    if (keep == null) return;
    await deps.health.disconnect(removeImported: !keep);
    if (mounted) setState(() => _message = 'Disconnected.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tk = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Health Connect')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: deps.settings,
          builder: (context, _) {
            final s = deps.settings;
            final available = _avail == HcAvailability.available;
            return ListView(
              padding: const EdgeInsets.all(Space.gutter),
              children: [
                Text(
                  'Share your logs with other health apps on this phone, and '
                  'bring theirs in. Nothing leaves the phone and nothing is '
                  'saved from Health Connect until you accept it.',
                  style: t.bodyMedium,
                ),
                if (_avail != null && !available) ...[
                  const SizedBox(height: Space.m),
                  Text(
                    _avail == HcAvailability.notInstalled
                        ? 'Health Connect is not installed on this phone. '
                              'Everything else in Patty works as normal.'
                        : 'Health Connect is not available on this phone. '
                              'Everything else in Patty works as normal.',
                    key: const Key('hc-unavailable'),
                    style: t.bodyMedium,
                  ),
                ],
                if (_message != null) ...[
                  const SizedBox(height: Space.m),
                  Text(
                    _message!,
                    key: const Key('hc-message'),
                    style: t.bodyMedium,
                  ),
                ],
                if (available) ...[
                  const SectionTitle('Data types'),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: Space.s),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.tokens.hairline),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('All data types', style: t.bodyLarge),
                        _SwitchLine(
                          label: 'Write all to Health Connect',
                          switchKey: const Key('hc-write-all'),
                          value: HcType.values.every(s.hcWrite.contains),
                          onChanged: (v) => _setAll(write: true, on: v),
                        ),
                        _SwitchLine(
                          label: 'Read all from Health Connect',
                          switchKey: const Key('hc-read-all'),
                          value: HcType.values.every(s.hcRead.contains),
                          onChanged: (v) => _setAll(write: false, on: v),
                        ),
                      ],
                    ),
                  ),
                  for (final type in HcType.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_typeNames[type]!, style: t.bodyLarge),
                          _SwitchLine(
                            label: 'Write to Health Connect',
                            switchKey: Key('hc-write-${type.name}'),
                            value: s.hcWrite.contains(type),
                            onChanged: (v) => _set(type, write: true, on: v),
                          ),
                          _SwitchLine(
                            label: 'Read from Health Connect',
                            switchKey: Key('hc-read-${type.name}'),
                            value: s.hcRead.contains(type),
                            onChanged: (v) => _set(type, write: false, on: v),
                          ),
                          const Hairline(),
                        ],
                      ),
                    ),
                  Text(
                    'Mood stays on your phone: Health Connect has no place '
                    'for it.',
                    style: t.bodySmall,
                  ),
                  const SectionTitle('Sync'),
                  PattyRow(
                    title: 'Sync now',
                    subtitle: s.hcLastSyncMs == null
                        ? 'Not synced yet'
                        : 'Last synced '
                              '${DateFormat('d MMM, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(s.hcLastSyncMs!))}',
                    trailing: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.sync, color: tk.ink3),
                    onTap: _busy ? null : _sync,
                  ),
                  StreamBuilder<int>(
                    stream: deps.health.watchPending(),
                    builder: (context, snap) {
                      final n = snap.data ?? 0;
                      return PattyRow(
                        title: 'Review incoming',
                        subtitle: n == 0 ? 'Nothing waiting' : '$n waiting',
                        trailing: Icon(Icons.chevron_right, color: tk.ink3),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => IncomingScreen(deps: deps),
                          ),
                        ),
                      );
                    },
                  ),
                  if (s.hcRules.isNotEmpty) ...[
                    const SectionTitle('Standing choices'),
                    for (final e in s.hcRules.entries)
                      PattyRow(
                        title:
                            '${e.value == 'accept' ? 'Always accept' : 'Always skip'}'
                            ' · ${_typeNames[HcType.values.firstWhere((x) => x.name == e.key.split('|').first)] ?? e.key}',
                        subtitle: 'From ${e.key.split('|').last}',
                        trailing: TextButton(
                          key: Key('hc-clear-${e.key}'),
                          onPressed: () => s.setHcRule(e.key, null),
                          child: const Text('Clear'),
                        ),
                      ),
                  ],
                  const SectionTitle('Disconnect'),
                  PattyRow(
                    title: 'Disconnect',
                    subtitle: 'Turn everything off',
                    trailing: Icon(Icons.chevron_right, color: tk.ink3),
                    onTap: _disconnect,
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

class _SwitchLine extends StatelessWidget {
  const _SwitchLine({
    required this.label,
    required this.switchKey,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final Key switchKey;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: Theme.of(context).textTheme.bodySmall),
      ),
      Switch(key: switchKey, value: value, onChanged: onChanged),
    ],
  );
}

/// Records from Health Connect waiting for a decision.
class IncomingScreen extends StatefulWidget {
  const IncomingScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<IncomingScreen> createState() => _IncomingScreenState();
}

class _IncomingScreenState extends State<IncomingScreen> {
  List<IncomingItem>? _items;
  AppDeps get deps => widget.deps;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final i = await deps.health.incoming();
    if (mounted) setState(() => _items = i);
  }

  Future<void> _do(Future<Object?> Function() f) async {
    await f();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final items = _items;
    final imp = deps.settings.imperial;
    final off = deps.repo.offsetMinutesAt(deps.repo.now);
    return Scaffold(
      appBar: AppBar(title: const Text('Incoming')),
      body: SafeArea(
        child: items == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.all(Space.gutter),
                children: [
                  if (items.isEmpty)
                    Text(
                      'Nothing is waiting. Records from other apps show up '
                      'here for you to accept or skip.',
                      key: const Key('hc-empty'),
                      style: t.bodyMedium,
                    ),
                  if (items.any((i) => !i.isDuplicate))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const Key('hc-accept-all'),
                        onPressed: () => _do(deps.health.acceptAllNew),
                        child: const Text('Accept all new'),
                      ),
                    ),
                  for (final i in items) ...[
                    Builder(
                      builder: (context) {
                        final d = describeLog(
                          previewOf(i.record, off),
                          imperial: imp,
                        );
                        final when = DateFormat('d MMM, HH:mm')
                            .format(i.record.start.add(Duration(minutes: off)));
                        final from = i.record.originName ?? i.record.origin;
                        return Column(
                          key: Key('hc-item-${i.record.externalId}'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PattyRow(
                              title: d.title,
                              subtitle: '${d.detail} · $when · from $from',
                            ),
                            if (i.duplicate case final mine?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.s),
                                child: Text(
                                  'Looks like your log: '
                                  '${describeLog(mine, imperial: imp).title}, '
                                  '${describeLog(mine, imperial: imp).detail}. '
                                  'You decide.',
                                  key: Key('hc-dup-${i.record.externalId}'),
                                  style: t.bodySmall,
                                ),
                              ),
                            Wrap(
                              spacing: Space.s,
                              children: i.isDuplicate
                                  ? [
                                      TextButton(
                                        onPressed: () => _do(
                                          () => deps.health.resolve(
                                            i.id,
                                            DuplicateChoice.keepMine,
                                          ),
                                        ),
                                        child: const Text('Keep mine'),
                                      ),
                                      TextButton(
                                        onPressed: () => _do(
                                          () => deps.health.resolve(
                                            i.id,
                                            DuplicateChoice.useTheirs,
                                          ),
                                        ),
                                        child: const Text('Use theirs'),
                                      ),
                                      TextButton(
                                        onPressed: () => _do(
                                          () => deps.health.resolve(
                                            i.id,
                                            DuplicateChoice.keepBoth,
                                          ),
                                        ),
                                        child: const Text('Keep both'),
                                      ),
                                    ]
                                  : [
                                      TextButton(
                                        onPressed: () =>
                                            _do(() => deps.health.accept(i.id)),
                                        child: const Text('Accept'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            _do(() => deps.health.skip(i.id)),
                                        child: const Text('Skip'),
                                      ),
                                      PopupMenuButton<String>(
                                        key: Key(
                                          'hc-more-${i.record.externalId}',
                                        ),
                                        tooltip: 'More',
                                        onSelected: (v) => _do(
                                          () => v == 'accept'
                                              ? deps.health.accept(
                                                  i.id,
                                                  remember: true,
                                                )
                                              : deps.health.skip(
                                                  i.id,
                                                  remember: true,
                                                ),
                                        ),
                                        itemBuilder: (_) => [
                                          PopupMenuItem(
                                            value: 'accept',
                                            child: Text(
                                              'Always accept from $from',
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'skip',
                                            child: Text(
                                              'Always skip from $from',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
