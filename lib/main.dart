import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/deps.dart';
import 'backup/backup_io.dart';
import 'backup/backup_service.dart';
import 'app/patty_app.dart';
import 'data/database.dart';
import 'data/key_store.dart';
import 'data/library_repository.dart';
import 'data/log_repository.dart';
import 'data/planner_repository.dart';
import 'data/secure_database.dart';
import 'lock/biometric_auth.dart';
import 'lock/lock_service.dart';
import 'lock/secret_store.dart';
import 'reminders/battery_optimizer.dart';
import 'reminders/reminder_scheduler.dart';
import 'reminders/reminder_service.dart';
import 'settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  await repo.purgeExpired();
  final library = LibraryRepository(db);
  await library.seedIfEmpty();
  final lock = LockService(SecureSecretStore(), LocalAuthBiometrics());
  await lock.load();
  final planner = PlannerRepository(db);
  final reminders = ReminderService(
    settings,
    planner,
    LocalNotificationsScheduler(),
  );
  runApp(
    PattyApp(
      deps: AppDeps(
        db: db,
        repo: repo,
        settings: settings,
        library: library,
        planner: planner,
        backup: BackupService(db, repo, library: library),
        io: SystemBackupIo(),
        lock: lock,
        reminders: reminders,
        battery: SystemBatteryOptimizer(),
      ),
    ),
  );
}
