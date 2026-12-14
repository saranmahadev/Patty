import '../backup/backup_io.dart';
import '../backup/backup_service.dart';
import '../data/database.dart';
import '../data/library_repository.dart';
import '../data/log_repository.dart';
import '../data/planner_repository.dart';
import '../health/health_sync.dart';
import '../lock/lock_service.dart';
import '../photos/photo_picker.dart';
import '../photos/photo_service.dart';
import '../reminders/battery_optimizer.dart';
import '../reminders/reminder_service.dart';
import '../domain/log.dart';
import '../settings/app_settings.dart';
import '../widgets/widget_host.dart';

/// Everything a screen may depend on, handed down from the top.
class AppDeps {
  AppDeps({
    required this.db,
    required this.repo,
    required this.settings,
    required this.library,
    required this.planner,
    required this.backup,
    required this.io,
    required this.lock,
    required this.reminders,
    required this.battery,
    required this.photos,
    required this.picker,
    required this.health,
    required this.widgets,
  });

  final AppDatabase db;
  final LogRepository repo;
  final AppSettings settings;
  final LibraryRepository library;
  final PlannerRepository planner;
  final BackupService backup;
  final BackupIo io;
  final LockService lock;
  final ReminderService reminders;
  final BatteryOptimizer battery;
  final PhotoService photos;
  final PhotoPicker picker;
  final HealthSync health;
  final WidgetHost widgets;

  int get offsetMinutes => repo.now.toLocal().timeZoneOffset.inMinutes;

  /// Today's local day key, from the repository's clock.
  String get today {
    final utc = repo.now;
    return dayKey(utc.add(utc.toLocal().timeZoneOffset));
  }

  DateTime get nowLocal {
    final utc = repo.now;
    return utc.add(utc.toLocal().timeZoneOffset);
  }
}
