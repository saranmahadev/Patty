import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as c;
import 'package:cryptography/cryptography.dart';
import 'package:intl/intl.dart';

import '../data/database.dart';
import '../data/library_repository.dart';
import '../data/log_repository.dart';
import '../domain/log.dart';
import 'csv.dart';

enum BackupError {
  notBackup,
  corrupt,
  checksum,
  newerSchema,
  needsPassphrase,
  wrongPassphrase,
}

class BackupException implements Exception {
  BackupException(this.kind, this.message);
  final BackupError kind;
  final String message;
  @override
  String toString() => message;
}

class RestoreResult {
  const RestoreResult({required this.rows, this.settings});
  final int rows;
  final Map<String, dynamic>? settings;
}

/// Export, restore and delete for the whole database. A restore checks the
/// file first and then replaces everything in one transaction.
class BackupService {
  BackupService(this.db, this.repo, {this.library, DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());
  final AppDatabase db;
  final LogRepository repo;
  final LibraryRepository? library;
  final DateTime Function() _clock;

  static const format = 'patty-backup';
  static const encryptedFormat = 'patty-backup-encrypted';
  static const defaultIterations = 150000;

  /// Parents before children, so restore can insert in order and delete in
  /// reverse.
  static const tableOrder = [
    'log',
    'water_log',
    'weight_log',
    'measurement_log',
    'mood_log',
    'sleep_log',
    'workout_log',
    'workout_set',
    'food_log',
    'food',
    'recipe',
    'recipe_item',
    'exercise',
    'workout_template',
    'goal',
    'habit',
    'habit_day',
  ];

  static String checksum(Object? data, Object? settings) => c.sha256
      .convert(utf8.encode(jsonEncode({'data': data, 'settings': settings})))
      .toString();

  // ---- export -------------------------------------------------------------

  Future<String> exportJson({Map<String, dynamic>? settings}) async {
    final data = <String, Object?>{};
    for (final t in tableOrder) {
      final rows = await db
          .customSelect('SELECT * FROM "$t" ORDER BY 1, 2')
          .get();
      data[t] = [for (final r in rows) r.data];
    }
    return jsonEncode({
      'format': format,
      'version': 1,
      'schemaVersion': db.schemaVersion,
      'createdAt': _clock().toUtc().toIso8601String(),
      'data': data,
      'settings': settings,
      'sha256': checksum(data, settings),
    });
  }

  Future<Uint8List> exportEncrypted(
    String passphrase, {
    Map<String, dynamic>? settings,
    int iterations = defaultIterations,
  }) async {
    final plain = utf8.encode(await exportJson(settings: settings));
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final nonce = List<int>.generate(12, (_) => rnd.nextInt(256));
    final key = await _derive(passphrase, salt, iterations);
    final box = await AesGcm.with256bits().encrypt(
      plain,
      secretKey: SecretKey(key),
      nonce: nonce,
    );
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': encryptedFormat,
          'version': 1,
          'kdf': 'pbkdf2-hmac-sha256',
          'iterations': iterations,
          'salt': base64.encode(salt),
          'nonce': base64.encode(nonce),
          'cipher': base64.encode(box.cipherText),
          'mac': base64.encode(box.mac.bytes),
        }),
      ),
    );
  }

  static Future<List<int>> _derive(
    String pass,
    List<int> salt,
    int iterations,
  ) => Isolate.run(() async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final k = await kdf.deriveKeyFromPassword(password: pass, nonce: salt);
    return k.extractBytes();
  });

  Future<Map<String, String>> exportCsv() async {
    String d(Log l) => dayKey(l.local);
    String t(Log l) => DateFormat('HH:mm').format(l.local);
    String hm(int m) =>
        '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    final logs = await repo.all();
    Iterable<T> of<T extends Log>() => logs.whereType<T>().toList().reversed;
    final files = <String, String>{
      'water.csv': csvTable(
        ['date', 'time', 'ml'],
        [
          for (final l in of<WaterLog>()) [d(l), t(l), l.ml],
        ],
      ),
      'weight.csv': csvTable(
        ['date', 'time', 'kg', 'body_fat_pct', 'note'],
        [
          for (final l in of<WeightLog>())
            [d(l), t(l), l.kg, l.bodyFatPct, l.note],
        ],
      ),
      'measurements.csv': csvTable(
        ['date', 'time', 'site', 'cm', 'note'],
        [
          for (final l in of<MeasurementLog>())
            [d(l), t(l), l.site, l.cm, l.note],
        ],
      ),
      'mood.csv': csvTable(
        ['date', 'time', 'level', 'energy', 'stress', 'note'],
        [
          for (final l in of<MoodLog>())
            [d(l), t(l), l.level, l.energy, l.stress, l.note],
        ],
      ),
      'sleep.csv': csvTable(
        ['date', 'time', 'bed', 'wake', 'minutes', 'quality', 'note'],
        [
          for (final l in of<SleepLog>())
            [
              d(l),
              t(l),
              hm(l.bedMinutes),
              hm(l.wakeMinutes),
              (l.wakeMinutes - l.bedMinutes) % 1440,
              l.quality,
              l.note,
            ],
        ],
      ),
      'workouts.csv': csvTable(
        ['date', 'time', 'kind', 'name', 'minutes', 'distance_km', 'note'],
        [
          for (final l in of<WorkoutLog>())
            [
              d(l),
              t(l),
              l.kind.name,
              l.name,
              l.durationMin,
              l.distanceKm,
              l.note,
            ],
        ],
      ),
      'workout_sets.csv': csvTable(
        ['date', 'time', 'exercise', 'reps', 'weight_kg'],
        [
          for (final l in of<WorkoutLog>())
            for (final s in l.sets)
              [d(l), t(l), s.exercise, s.reps, s.weightKg],
        ],
      ),
      'food.csv': csvTable(
        [
          'date',
          'time',
          'meal',
          'name',
          'grams',
          'kcal',
          'protein',
          'carbs',
          'fat',
          'fiber',
        ],
        [
          for (final l in of<FoodLog>())
            [
              d(l),
              t(l),
              l.meal.name,
              l.name,
              l.grams,
              l.nutrition.kcal,
              l.nutrition.protein,
              l.nutrition.carbs,
              l.nutrition.fat,
              l.nutrition.fiber,
            ],
        ],
      ),
    };
    Future<String> table(String name, List<String> cols, String order) async {
      final rows = await db
          .customSelect(
            'SELECT ${cols.map((e) => '"$e"').join(',')} '
            'FROM "$name" ORDER BY $order',
          )
          .get();
      return csvTable(cols, [
        for (final r in rows) [for (final k in cols) r.data[k]],
      ]);
    }

    files['goals.csv'] = await table('goal', [
      'name',
      'category',
      'kind',
      'metric',
      'target',
      'unit',
      'baseline',
      'start_date',
      'target_date',
      'status',
      'completed_date',
    ], 'start_date');
    files['habits.csv'] = await table('habit', [
      'name',
      'category',
      'times_per_week',
      'start_date',
    ], 'start_date');
    files['habit_days.csv'] = csvTable(
      ['habit', 'day', 'state'],
      [
        for (final r
            in await db
                .customSelect(
                  'SELECT h.name AS n, d.day AS day, d.state AS state '
                  'FROM habit_day d JOIN habit h ON h.id = d.habit_id '
                  'ORDER BY d.day',
                )
                .get())
          [r.data['n'], r.data['day'], r.data['state']],
      ],
    );
    return files;
  }

  Future<Uint8List> exportZip({Map<String, dynamic>? settings}) async {
    final a = Archive();
    void add(String name, String text) {
      final b = utf8.encode(text);
      a.addFile(ArchiveFile(name, b.length, b));
    }

    add('backup.json', await exportJson(settings: settings));
    for (final e in (await exportCsv()).entries) {
      add('csv/${e.key}', e.value);
    }
    add(
      'README.txt',
      'Patty backup\n\n'
          'backup.json  everything, restorable in Patty (Settings, Backup).\n'
          'csv/         one spreadsheet file per tracker.\n\n'
          'Dates are your local dates. Nothing in this file left your device.\n',
    );
    return Uint8List.fromList(ZipEncoder().encode(a));
  }

  /// Only the spreadsheet files, zipped.
  Future<Uint8List> exportCsvZip() async {
    final a = Archive();
    for (final e in (await exportCsv()).entries) {
      final b = utf8.encode(e.value);
      a.addFile(ArchiveFile(e.key, b.length, b));
    }
    return Uint8List.fromList(ZipEncoder().encode(a));
  }

  // ---- restore ------------------------------------------------------------

  Future<RestoreResult> restoreBytes(
    List<int> bytes, {
    String? passphrase,
  }) async {
    var text = _text(bytes);
    var env = _json(text);
    if (env['format'] == encryptedFormat) {
      if (passphrase == null) {
        throw BackupException(
          BackupError.needsPassphrase,
          'This backup is protected. Enter its passphrase.',
        );
      }
      text = await _decrypt(env, passphrase);
      env = _json(text);
    }
    if (env['format'] != format) {
      throw BackupException(
        BackupError.notBackup,
        'This is not a Patty backup.',
      );
    }
    final schema = env['schemaVersion'];
    if (schema is! int) {
      throw BackupException(BackupError.corrupt, 'The backup is damaged.');
    }
    if (schema > db.schemaVersion) {
      throw BackupException(
        BackupError.newerSchema,
        'This backup is from a newer version of Patty. Update the app first.',
      );
    }
    final data = env['data'];
    if (data is! Map || env['sha256'] is! String) {
      throw BackupException(BackupError.corrupt, 'The backup is damaged.');
    }
    final settings = env['settings'];
    if (checksum(data, settings) != env['sha256']) {
      throw BackupException(
        BackupError.checksum,
        'The backup failed its integrity check. Nothing was changed.',
      );
    }
    final plan = await _plan(data);
    var n = 0;
    await db.transaction(() async {
      for (final t in tableOrder.reversed) {
        await db.customStatement('DELETE FROM "$t"');
      }
      for (final t in tableOrder) {
        for (final row in plan[t]!) {
          final cols = row.keys.toList();
          await db.customStatement(
            'INSERT INTO "$t" (${cols.map((e) => '"$e"').join(',')}) '
            'VALUES (${List.filled(cols.length, '?').join(',')})',
            [for (final k in cols) row[k]],
          );
          n++;
        }
      }
    });
    return RestoreResult(
      rows: n,
      settings: settings is Map ? Map<String, dynamic>.from(settings) : null,
    );
  }

  String _text(List<int> bytes) {
    if (bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4b) {
      try {
        final f = ZipDecoder()
            .decodeBytes(bytes)
            .files
            .firstWhere((f) => f.name == 'backup.json');
        return utf8.decode(f.content as List<int>);
      } catch (_) {
        throw BackupException(
          BackupError.notBackup,
          'This ZIP has no Patty backup in it.',
        );
      }
    }
    try {
      return utf8.decode(bytes);
    } catch (_) {
      throw BackupException(
        BackupError.notBackup,
        'This is not a Patty backup.',
      );
    }
  }

  Map<String, dynamic> _json(String text) {
    try {
      final j = jsonDecode(text);
      if (j is Map<String, dynamic>) return j;
    } catch (_) {
      throw BackupException(
        BackupError.corrupt,
        'This file is damaged or is not a Patty backup.',
      );
    }
    throw BackupException(BackupError.notBackup, 'This is not a Patty backup.');
  }

  Future<String> _decrypt(Map<String, dynamic> env, String pass) async {
    try {
      final salt = base64.decode(env['salt'] as String);
      final key = await _derive(pass, salt, env['iterations'] as int);
      final plain = await AesGcm.with256bits().decrypt(
        SecretBox(
          base64.decode(env['cipher'] as String),
          nonce: base64.decode(env['nonce'] as String),
          mac: Mac(base64.decode(env['mac'] as String)),
        ),
        secretKey: SecretKey(key),
      );
      return utf8.decode(plain);
    } on SecretBoxAuthenticationError {
      throw BackupException(
        BackupError.wrongPassphrase,
        'That passphrase does not open this backup.',
      );
    } on BackupException {
      rethrow;
    } catch (_) {
      throw BackupException(BackupError.corrupt, 'The backup is damaged.');
    }
  }

  /// Rows per table with only known columns and plain values.
  Future<Map<String, List<Map<String, Object?>>>> _plan(Map data) async {
    final out = <String, List<Map<String, Object?>>>{};
    for (final t in tableOrder) {
      final cols = {
        for (final r in await db.customSelect('PRAGMA table_info("$t")').get())
          r.data['name'] as String,
      };
      final rows = data[t];
      if (rows == null) {
        out[t] = const [];
        continue;
      }
      if (rows is! List) {
        throw BackupException(BackupError.corrupt, 'The backup is damaged.');
      }
      out[t] = [
        for (final r in rows)
          if (r is Map)
            {
              for (final e in r.entries)
                if (cols.contains(e.key) && _plain(e.value))
                  e.key as String: e.value is bool
                      ? (e.value as bool ? 1 : 0)
                      : e.value,
            }
          else
            throw BackupException(
              BackupError.corrupt,
              'The backup is damaged.',
            ),
      ];
    }
    return out;
  }

  bool _plain(Object? v) => v == null || v is num || v is String || v is bool;

  // ---- delete -------------------------------------------------------------

  /// Empties every table, then restores the built-in foods and exercises.
  Future<void> deleteAll() async {
    await db.transaction(() async {
      for (final t in tableOrder.reversed) {
        await db.customStatement('DELETE FROM "$t"');
      }
    });
    await library?.seedIfEmpty();
  }
}
