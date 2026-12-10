import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../data/database.dart';
import '../data/log_repository.dart';
import '../domain/log.dart';
import '../domain/log_type.dart';
import '../settings/app_settings.dart';
import 'hc_duplicates.dart';
import 'hc_mapper.dart';
import 'hc_models.dart';
import 'health_store.dart';

enum DuplicateChoice { keepMine, useTheirs, keepBoth }

/// A record waiting for the user's decision.
class IncomingItem {
  const IncomingItem(this.id, this.record, this.duplicate);
  final String id;
  final HcRecord record;

  /// The log of mine this record looks like, if any.
  final Log? duplicate;
  bool get isDuplicate => duplicate != null;
}

/// Moves records between the log and Health Connect.
///
/// Writing: a saved log is written right after saving. Reading: nothing is
/// saved on its own; records wait in the inbox until the user accepts them.
class HealthSync {
  HealthSync(
    this.db,
    this.repo,
    this.settings,
    this.store, {
    this.debounce = const Duration(seconds: 1),
  });

  final AppDatabase db;
  final LogRepository repo;
  final AppSettings settings;
  final HealthStore store;
  final Duration debounce;

  /// Reads reach back this far and no further.
  static const readWindow = Duration(days: 30);

  StreamSubscription<Set<TableUpdate>>? _sub;
  Timer? _timer;
  Future<void>? _chain;

  /// Writes each log shortly after it is saved or changed.
  void start() {
    _sub ??= db.tableUpdates(TableUpdateQuery.onTable(db.logs)).listen((_) {
      if (settings.hcWrite.isEmpty) return;
      _timer?.cancel();
      _timer = Timer(debounce, () {
        pushPending().catchError((Object _) {});
      });
    });
  }

  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _sub = null;
  }

  Future<void> _serial(Future<void> Function() f) {
    // Starts straight away when nothing is running, so it never waits on a
    // future created in another zone.
    final prev = _chain;
    final next = prev == null ? f() : prev.then((_) => f());
    _chain = next.catchError((Object _) {});
    return next;
  }

  Future<bool> _ready() async =>
      await store.availability() == HcAvailability.available;

  // ---- writing --------------------------------------------------------------

  Future<void> pushPending() => _serial(_push);

  Future<void> _push() async {
    final types = settings.hcWrite;
    if (types.isEmpty || !await _ready()) return;
    final names = [
      for (final t in LogType.values)
        if (types.contains(HcMapper.typeOf(t))) t.name,
    ];
    final rows = await db
        .customSelect(
          'SELECT id, type, deleted_at_ms, '
          'COALESCE(edited_at_ms, created_at_ms) AS stamp FROM log '
          "WHERE source = 'patty' AND type IN "
          '(${List.filled(names.length, '?').join(',')}) AND ('
          '(deleted_at_ms IS NULL AND (hc_written_ms IS NULL OR '
          'hc_written_ms != COALESCE(edited_at_ms, created_at_ms))) OR '
          '(deleted_at_ms IS NOT NULL AND hc_written_ms IS NOT NULL))',
          variables: [for (final n in names) Variable<String>(n)],
          readsFrom: {db.logs},
        )
        .get();
    final toWrite = <HcRecord>[];
    final stamps = <String, int>{};
    for (final r in rows) {
      final id = r.read<String>('id');
      final type = HcMapper.typeOf(
        LogType.values.byName(r.read<String>('type')),
      );
      if (type == null) continue;
      if (r.data['deleted_at_ms'] != null) {
        await store.delete(type, [id]);
        await _setWritten(id, null);
        continue;
      }
      final log = await repo.getById(id);
      final stamp = r.read<int>('stamp');
      final rec = log == null ? null : HcMapper.fromLog(log, stamp);
      if (rec == null) continue;
      toWrite.add(rec);
      stamps[id] = stamp;
    }
    if (toWrite.isEmpty) return;
    await store.write(toWrite);
    for (final e in stamps.entries) {
      await _setWritten(e.key, e.value);
    }
  }

  Future<void> _setWritten(String id, int? stamp) => db.customStatement(
    'UPDATE log SET hc_written_ms = ? WHERE id = ?',
    [stamp, id],
  );

  // ---- reading --------------------------------------------------------------

  Future<void> pull() => _serial(_pull);

  Future<void> _pull() async {
    final types = settings.hcRead;
    if (types.isEmpty || !await _ready()) return;
    final to = repo.now;
    final from = to.subtract(readWindow);
    for (final t in types) {
      final records = await store.read(t, from, to);
      final logType = LogType.values.firstWhere((l) => HcMapper.typeOf(l) == t);
      List<Log>? mine;
      for (final r in records) {
        if (r.origin == store.ownPackage) continue;
        if (await _seen(r.externalId)) continue;
        mine ??= await repo.between(
          dayKey(from.subtract(const Duration(days: 1))),
          dayKey(to.add(const Duration(days: 1))),
          types: {logType},
        );
        final dup = HcDuplicates.find(r, mine);
        final rule = settings.hcRules['${t.name}|${r.origin}'];
        final id = const Uuid().v4();
        final settled = dup == null && rule != null;
        await db
            .into(db.hcInbox)
            .insert(
              HcInboxCompanion.insert(
                id: id,
                type: t.name,
                externalId: r.externalId,
                origin: r.origin,
                originName: Value(r.originName),
                startMs: r.start.millisecondsSinceEpoch,
                payload: jsonEncode(r.toJson()),
                state: Value(settled && rule == 'skip' ? 'skipped' : 'pending'),
                duplicateOf: Value(dup?.id),
                receivedMs: repo.now.millisecondsSinceEpoch,
              ),
            );
        if (settled && rule == 'accept') await _accept(id);
      }
    }
  }

  Future<bool> _seen(String externalId) async {
    final r = await db
        .customSelect(
          'SELECT 1 FROM log WHERE external_id = ?1 '
          'UNION SELECT 1 FROM hc_inbox WHERE external_id = ?1 LIMIT 1',
          variables: [Variable<String>(externalId)],
          readsFrom: {db.logs, db.hcInbox},
        )
        .get();
    return r.isNotEmpty;
  }

  /// Writes what is waiting out and reads what is new.
  Future<void> syncNow() async {
    if (!await _ready()) return;
    await pushPending();
    await pull();
    await settings.setHcLastSync(repo.now.millisecondsSinceEpoch);
  }

  // ---- the inbox ------------------------------------------------------------

  Stream<int> watchPending() => db
      .customSelect(
        "SELECT COUNT(*) AS c FROM hc_inbox WHERE state = 'pending'",
        readsFrom: {db.hcInbox},
      )
      .watchSingle()
      .map((r) => r.read<int>('c'));

  Future<List<IncomingItem>> incoming() async {
    final rows =
        await (db.select(db.hcInbox)
              ..where((r) => r.state.equals('pending'))
              ..orderBy([(r) => OrderingTerm.desc(r.startMs)]))
            .get();
    return [
      for (final r in rows)
        IncomingItem(
          r.id,
          HcRecord.fromJson(jsonDecode(r.payload) as Map),
          await _live(r.duplicateOf),
        ),
    ];
  }

  Future<Log?> _live(String? id) async {
    if (id == null) return null;
    final l = await repo.getById(id);
    return l == null || l.deletedAt != null ? null : l;
  }

  /// Adds the record to the log. Returns the new log id.
  Future<String?> accept(String inboxId, {bool remember = false}) async {
    final id = await _accept(inboxId);
    if (remember && id != null) await _remember(inboxId, 'accept');
    return id;
  }

  Future<void> skip(String inboxId, {bool remember = false}) async {
    await (db.update(db.hcInbox)..where((r) => r.id.equals(inboxId))).write(
      const HcInboxCompanion(state: Value('skipped')),
    );
    if (remember) await _remember(inboxId, 'skip');
  }

  Future<String?> resolve(String inboxId, DuplicateChoice c) async {
    final row = await (db.select(
      db.hcInbox,
    )..where((r) => r.id.equals(inboxId))).getSingleOrNull();
    if (row == null) return null;
    switch (c) {
      case DuplicateChoice.keepMine:
        await skip(inboxId);
        return null;
      case DuplicateChoice.useTheirs:
        final dup = row.duplicateOf;
        if (dup != null) await repo.softDelete(dup);
        return _accept(inboxId);
      case DuplicateChoice.keepBoth:
        return _accept(inboxId);
    }
  }

  /// Accepts every waiting record that does not look like a duplicate.
  Future<int> acceptAllNew() async {
    var n = 0;
    for (final i in await incoming()) {
      if (i.isDuplicate) continue;
      if (await _accept(i.id) != null) n++;
    }
    return n;
  }

  Future<void> _remember(String inboxId, String rule) async {
    final row = await (db.select(
      db.hcInbox,
    )..where((r) => r.id.equals(inboxId))).getSingleOrNull();
    if (row != null) {
      await settings.setHcRule('${row.type}|${row.origin}', rule);
    }
  }

  Future<String?> _accept(String inboxId) async {
    final row = await (db.select(
      db.hcInbox,
    )..where((r) => r.id.equals(inboxId))).getSingleOrNull();
    if (row == null || row.state != 'pending') return null;
    final r = HcRecord.fromJson(jsonDecode(row.payload) as Map);
    final id = await _create(r);
    await db.customStatement(
      "UPDATE log SET source = 'healthconnect', external_id = ?, "
      'external_origin = ?, '
      'hc_written_ms = COALESCE(edited_at_ms, created_at_ms) WHERE id = ?',
      [r.externalId, r.originName ?? r.origin, id],
    );
    await (db.update(db.hcInbox)..where((x) => x.id.equals(inboxId))).write(
      const HcInboxCompanion(state: Value('accepted')),
    );
    return id;
  }

  Future<String> _create(HcRecord r) {
    switch (r.type) {
      case HcType.weight:
        return repo.createWeight(r.kg!, bodyFatPct: r.bodyFatPct, at: r.start);
      case HcType.water:
        return repo.createWater(r.ml!, at: r.start);
      case HcType.sleep:
        final off = Duration(minutes: repo.offsetMinutesAt(r.end));
        final bed = r.start.add(off), wake = r.end.add(off);
        return repo.createSleep(
          bedMinutes: bed.hour * 60 + bed.minute,
          wakeMinutes: wake.hour * 60 + wake.minute,
          wake: r.end,
        );
      case HcType.workout:
        final min = r.end.difference(r.start).inMinutes;
        return repo.createWorkout(
          kind: r.kind ?? WorkoutKind.other,
          name: r.name,
          durationMin: min < 1 ? 1 : min,
          distanceKm: r.distanceKm,
          at: r.start,
        );
      case HcType.food:
        return repo.createFood(
          meal: r.meal ?? MealType.snack,
          name: (r.name ?? '').trim().isEmpty ? 'Food' : r.name!,
          grams: 1,
          nutrition: r.nutrition ?? Nutrition.zero,
          at: r.start,
        );
    }
  }

  // ---- labels and disconnect ------------------------------------------------

  /// The app each imported log came from, by log id (others are absent).
  Future<Map<String, String>> sourcesFor(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return {};
    final rows = await db
        .customSelect(
          "SELECT id, external_origin FROM log WHERE source = 'healthconnect' "
          'AND id IN (${List.filled(list.length, '?').join(',')})',
          variables: [for (final i in list) Variable<String>(i)],
          readsFrom: {db.logs},
        )
        .get();
    return {
      for (final r in rows)
        r.read<String>('id'): r.read<String?>('external_origin') ?? '',
    };
  }

  /// Turns everything off. Imported logs are kept or removed as asked; the
  /// user's own logs are never touched.
  Future<void> disconnect({required bool removeImported}) async {
    dispose();
    await settings.setHcRead({});
    await settings.setHcWrite({});
    await settings.setHcLastSync(null);
    for (final k in settings.hcRules.keys.toList()) {
      await settings.setHcRule(k, null);
    }
    await (db.delete(db.hcInbox)..where((r) => r.state.equals('pending'))).go();
    if (removeImported) {
      await (db.delete(
        db.logs,
      )..where((l) => l.source.equals('healthconnect'))).go();
    }
  }
}
