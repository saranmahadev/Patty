import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patty/backup/backup_service.dart';
import 'package:patty/data/library_repository.dart';
import 'package:patty/settings/app_settings.dart';
import 'package:patty/widgets/widget_publisher.dart';

import '../support/fake_widgets.dart';
import '../support/repo_harness.dart';

const _quick = Duration(milliseconds: 5);

/// Waits until [ok] holds (up to 5 s), so a slow machine cannot fail a test.
Future<void> _until(bool Function() ok) async {
  for (var i = 0; i < 1000 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

bool _water(FakeWidgetHost f, String v) =>
    f.published.isNotEmpty &&
    (jsonDecode(f.published.last) as Map)['water']?['value'] == v;

Map<String, dynamic> _last(FakeWidgetHost f) =>
    jsonDecode(f.published.last) as Map<String, dynamic>;

void main() {
  late RepoHarness h;
  late AppSettings s;
  late FakeWidgetHost host;
  late WidgetPublisher p;
  setUp(() {
    h = RepoHarness();
    s = AppSettings.inMemory(onboarded: true);
    host = FakeWidgetHost();
    p = WidgetPublisher(
      repo: h.repo,
      settings: s,
      host: host,
      today: () => '2026-11-22',
      nowLocal: () => h.now,
      debounce: _quick,
    );
  });
  tearDown(() async {
    p.dispose();
    await h.close();
  });

  test('WGT-9 publishes at start, then after each log and setting', () async {
    p.start();
    await _until(() => _water(host, '0'));
    expect(_last(host)['water']['value'], '0');
    final id = await h.repo.createWater(500);
    await _until(() => _water(host, '500'));
    expect(_last(host)['water']['value'], '500');
    await h.repo.softDelete(id);
    await _until(() => _water(host, '0'));
    expect(_last(host)['water']['value'], '0', reason: 'Trash is not counted');
    await s.setWidgetShowValues(false);
    await _until(() => (_last(host)['show'] as bool) == false);
    expect(_last(host)['show'], false);
  });

  test('WGT-9 publishNow builds from the database at that moment', () async {
    await h.repo.createWater(750);
    await p.publishNow();
    expect(_last(host)['water']['value'], '750');
  });

  test('WGT-10 a failing store never stops the app or a log', () async {
    host.failing = true;
    p.start();
    final id = await h.repo.createWater(250);
    await p.publishNow();
    expect(id, isNotEmpty);
    host.failing = false;
    await h.repo.createWater(250);
    await _until(() => _water(host, '500'));
    expect(_last(host)['water']['value'], '500');
  });

  test('WGT-11 delete all data leaves a snapshot with zero totals', () async {
    await h.repo.createWater(500);
    await h.repo.createMood(4);
    p.start();
    await _until(() => _water(host, '500'));
    expect(_last(host)['water']['value'], '500');
    await BackupService(
      h.db,
      h.repo,
      library: LibraryRepository(h.db),
    ).deleteAll();
    await _until(() => _water(host, '0'));
    final m = _last(host);
    expect(m['water']['value'], '0');
    expect(m['mood']['last'], 'Not logged');
  });
}
