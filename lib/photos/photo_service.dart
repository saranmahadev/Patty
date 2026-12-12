import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:uuid/uuid.dart';

import '../data/database.dart';
import 'photo_processor.dart';
import 'photo_vault.dart';

class Attachment {
  const Attachment({
    required this.id,
    required this.logId,
    required this.width,
    required this.height,
    required this.createdAtMs,
  });
  final String id, logId;
  final int width, height, createdAtMs;
}

/// A weigh-in's photo with the date and weight it was taken at.
class ProgressPhoto {
  const ProgressPhoto(this.photo, this.localDay, this.kg);
  final Attachment photo;
  final String localDay;
  final double kg;
}

/// Photos on weigh-ins and meals: rows in the database, files in the vault.
class PhotoService {
  PhotoService(
    this.db,
    this.vault,
    this.processor, {
    String Function()? newId,
    DateTime Function()? clock,
  }) : _newId = newId ?? (() => const Uuid().v4()),
       _clock = clock ?? DateTime.now;
  final AppDatabase db;
  final PhotoVault vault;
  final PhotoProcessor processor;
  final String Function() _newId;
  final DateTime Function() _clock;

  static const maxPerLog = 4;

  /// The profile photo lives in the vault under this id and has no row.
  static const avatarId = 'avatar';

  /// Stores [raw] as the profile photo (resized, no location data).
  Future<void> setAvatar(Uint8List raw) async {
    final p = await processor.process(raw);
    await vault.put(avatarId, p.full, p.thumb);
  }

  Future<Uint8List?> readAvatar({bool thumb = true}) =>
      vault.read(avatarId, thumb: thumb);

  Future<void> removeAvatar() => vault.delete(avatarId);

  Attachment _row(Map<String, Object?> r) => Attachment(
    id: r['id']! as String,
    logId: r['log_id']! as String,
    width: r['width']! as int,
    height: r['height']! as int,
    createdAtMs: r['created_at_ms']! as int,
  );

  /// Adds a photo to a weight or food log. Throws [FormatException] if it
  /// is not an image, [ArgumentError] for another kind of log or a fifth
  /// photo, and [StateError] if the log does not exist.
  Future<String> add(String logId, Uint8List raw) async {
    final log = await db
        .customSelect(
          'SELECT type FROM log WHERE id = ? AND deleted_at_ms IS NULL',
          variables: [_v(logId)],
        )
        .getSingleOrNull();
    if (log == null) throw StateError('No such log');
    final type = log.data['type'];
    if (type != 'weight' && type != 'food') {
      throw ArgumentError('Photos go on weigh-ins and meals only');
    }
    final count = await db
        .customSelect(
          'SELECT COUNT(*) AS n FROM attachment WHERE log_id = ?',
          variables: [_v(logId)],
        )
        .getSingle();
    if ((count.data['n']! as int) >= maxPerLog) {
      throw ArgumentError('A log can have up to $maxPerLog photos');
    }
    final p = await processor.process(raw);
    final id = _newId();
    await vault.put(id, p.full, p.thumb);
    await db.customStatement(
      'INSERT INTO attachment (id, log_id, width, height, created_at_ms) '
      'VALUES (?, ?, ?, ?, ?)',
      [id, logId, p.width, p.height, _clock().millisecondsSinceEpoch],
    );
    return id;
  }

  Variable<Object> _v(Object o) => Variable(o);

  static const _live =
      'FROM attachment a JOIN log l ON l.id = a.log_id '
      'WHERE l.deleted_at_ms IS NULL';

  Future<List<Attachment>> forLog(String logId) async => [
    for (final r
        in await db
            .customSelect(
              'SELECT a.* $_live AND a.log_id = ? '
              'ORDER BY a.created_at_ms, a.id',
              variables: [_v(logId)],
            )
            .get())
      _row(r.data),
  ];

  Stream<List<Attachment>> watchForLog(String logId) => db
      .customSelect(
        'SELECT a.* $_live AND a.log_id = ? ORDER BY a.created_at_ms, a.id',
        variables: [_v(logId)],
        readsFrom: {db.attachments, db.logs},
      )
      .watch()
      .map((rs) => [for (final r in rs) _row(r.data)]);

  /// Photos on the logs of one local day (for the meal diary).
  Stream<List<Attachment>> watchByDay(String day) => db
      .customSelect(
        'SELECT a.* $_live AND l.local_day = ? ORDER BY a.created_at_ms, a.id',
        variables: [_v(day)],
        readsFrom: {db.attachments, db.logs},
      )
      .watch()
      .map((rs) => [for (final r in rs) _row(r.data)]);

  static const _progressSql =
      'SELECT a.*, l.local_day AS day, w.kg AS kg '
      'FROM attachment a JOIN log l ON l.id = a.log_id '
      'JOIN weight_log w ON w.log_id = l.id '
      'WHERE l.deleted_at_ms IS NULL AND l.type = \'weight\' '
      'ORDER BY l.created_at_ms DESC, a.created_at_ms DESC LIMIT ?';

  ProgressPhoto _progress(Map<String, Object?> r) =>
      ProgressPhoto(_row(r), r['day']! as String, (r['kg']! as num).toDouble());

  Future<List<ProgressPhoto>> progressPhotos({int limit = 24}) async => [
    for (final r
        in await db.customSelect(_progressSql, variables: [_v(limit)]).get())
      _progress(r.data),
  ];

  Stream<List<ProgressPhoto>> watchProgress({int limit = 24}) => db
      .customSelect(
        _progressSql,
        variables: [_v(limit)],
        readsFrom: {db.attachments, db.logs, db.weightLogs},
      )
      .watch()
      .map((rs) => [for (final r in rs) _progress(r.data)]);

  Future<Uint8List?> read(String id, {bool thumb = false}) =>
      vault.read(id, thumb: thumb);

  Future<void> remove(String id) async {
    await db.customStatement('DELETE FROM attachment WHERE id = ?', [id]);
    await vault.delete(id);
  }

  /// Deletes files that have no row (after a log was removed for good, a
  /// restore, or an interrupted save). Returns how many were removed.
  Future<int> sweep() async {
    final known = {
      avatarId,
      for (final r in await db.customSelect('SELECT id FROM attachment').get())
        r.data['id']! as String,
    };
    var n = 0;
    for (final id in await vault.ids()) {
      if (!known.contains(id)) {
        await vault.delete(id);
        n++;
      }
    }
    return n;
  }

  /// Every stored photo, decrypted, keyed by attachment id (for the ZIP
  /// backup).
  Future<Map<String, Uint8List>> exportFull() async {
    final out = <String, Uint8List>{};
    for (final r in await db.customSelect('SELECT id FROM attachment').get()) {
      final id = r.data['id']! as String;
      final b = await vault.read(id);
      if (b != null) out[id] = b;
    }
    final me = await vault.read(avatarId);
    if (me != null) out[avatarId] = me;
    return out;
  }

  /// After a restore: writes the files from the backup for the restored rows,
  /// drops rows whose file is not in the backup, then removes stray files.
  Future<void> afterRestore(Map<String, Uint8List> files) async {
    for (final r in await db.customSelect('SELECT id FROM attachment').get()) {
      final id = r.data['id']! as String;
      final f = files[id];
      if (f == null) {
        await db.customStatement('DELETE FROM attachment WHERE id = ?', [id]);
        continue;
      }
      await vault.put(id, f, await processor.thumbnail(f));
    }
    final me = files[avatarId];
    if (me == null) {
      await vault.delete(avatarId);
    } else {
      await vault.put(avatarId, me, await processor.thumbnail(me));
    }
    await sweep();
  }
}
