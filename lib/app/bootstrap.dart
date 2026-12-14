import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../backup/backup_io.dart';
import '../backup/backup_service.dart';
import '../data/database.dart';
import '../data/key_store.dart';
import '../data/library_repository.dart';
import '../data/log_repository.dart';
import '../data/planner_repository.dart';
import '../data/secure_database.dart';
import '../lock/biometric_auth.dart';
import '../lock/lock_service.dart';
import '../lock/secret_store.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../health/health_store.dart';
import '../health/health_sync.dart';
import '../photos/photo_picker.dart';
import '../photos/photo_processor.dart';
import '../photos/photo_service.dart';
import '../photos/photo_vault.dart';
import '../reminders/battery_optimizer.dart';
import '../reminders/reminder_scheduler.dart';
import '../reminders/reminder_service.dart';
import '../settings/app_settings.dart';
import '../widgets/widget_host.dart';
import 'deps.dart';

/// Opens the encrypted database and builds everything the app depends on.
/// Used by `main` and by the background notification handler.
Future<AppDeps> openDeps({
  DidReceiveBackgroundCallback? onBackground,
  bool housekeeping = true,
}) async {
  final dir = await getApplicationSupportDirectory();
  final key = await SecureKeyStore().getOrCreateKey();
  final db = AppDatabase(
    openEncryptedDatabase(p.join(dir.path, 'patty.db'), key),
  );
  final settings = AppSettings(
    FileSettingsStore(File(p.join(dir.path, 'settings.json'))),
  );
  await settings.load();
  final repo = LogRepository(db);
  final library = LibraryRepository(db);
  if (housekeeping) {
    await repo.purgeExpired();
    await library.seedIfEmpty();
  }
  // The photo key is derived from the database key, so it also lives in
  // the Keystore and is never stored on its own.
  final photoKey = crypto.sha256.convert(utf8.encode('patty-photos:$key'));
  final photos = PhotoService(
    db,
    FilePhotoVault(Directory(p.join(dir.path, 'photos')), photoKey.bytes),
    ImagePhotoProcessor(),
  );
  if (housekeeping) await photos.sweep();
  final lock = LockService(SecureSecretStore(), LocalAuthBiometrics());
  await lock.load();
  final planner = PlannerRepository(db);
  final reminders = ReminderService(
    settings,
    planner,
    LocalNotificationsScheduler(onBackground: onBackground),
    repo,
  );
  return AppDeps(
    db: db,
    repo: repo,
    settings: settings,
    library: library,
    planner: planner,
    backup: BackupService(db, repo, library: library, photos: photos),
    io: SystemBackupIo(),
    lock: lock,
    reminders: reminders,
    battery: SystemBatteryOptimizer(),
    photos: photos,
    picker: SystemPhotoPicker(),
    health: HealthSync(db, repo, settings, ChannelHealthStore()),
    widgets: ChannelWidgetHost(),
  );
}

typedef DidReceiveBackgroundCallback =
    DidReceiveBackgroundNotificationResponseCallback;
