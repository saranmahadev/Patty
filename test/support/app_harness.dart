import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patty/app/deps.dart';
import 'package:patty/backup/backup_service.dart';
import 'package:patty/lock/lock_service.dart';
import 'package:patty/lock/secret_store.dart';
import 'package:patty/data/library_repository.dart';
import 'package:patty/data/planner_repository.dart';
import 'package:patty/app/patty_app.dart';
import 'package:patty/design/theme.dart';
import 'package:patty/settings/app_settings.dart';

import 'fake_backup_io.dart';
import 'fake_bio.dart';
import 'repo_harness.dart';

/// The real app on an in-memory database with a fixed clock.
class AppHarness {
  AppHarness({DateTime? start, FakeBackupIo? io, LockService? lock})
    : io = io ?? FakeBackupIo(),
      bio = FakeBio(),
      store = MemorySecretStore(),
      repoH = RepoHarness(start: start) {
    deps = AppDeps(
      db: repoH.db,
      repo: repoH.repo,
      settings: AppSettings.inMemory(),
      library: LibraryRepository(repoH.db),
      planner: PlannerRepository(repoH.db, newId: () => 'p${++_pn}'),
      backup: BackupService(
        repoH.db,
        repoH.repo,
        library: LibraryRepository(repoH.db),
      ),
      io: this.io,
      lock: lock ?? LockService(store, bio, iterations: 1000),
    );
  }

  int _pn = 0;
  final FakeBackupIo io;
  final FakeBio bio;
  final MemorySecretStore store;
  final RepoHarness repoH;
  late final AppDeps deps;

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(PattyApp(deps: deps));
    await t.pump(const Duration(milliseconds: 50));
  }

  /// Pumps one screen inside the themed app (no shell).
  Future<void> pumpScreen(WidgetTester t, Widget screen) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(theme: pattyTheme(Brightness.light), home: screen),
    );
    await t.pump(const Duration(milliseconds: 100));
  }

  /// Runs real async work (database) inside a widget test, then settles.
  Future<void> run(WidgetTester t, Future<void> Function() f) async {
    await t.runAsync(() async {
      await f();
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await t.pump(const Duration(milliseconds: 50));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 1));
    await t.runAsync(repoH.close);
  }
}
