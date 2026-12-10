import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:patty/backup/backup_screen.dart';
import 'package:patty/backup/trash_screen.dart';

import '../support/app_harness.dart';

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('BAK-13 export hands the file to the share seam', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(250);
    });
    await h.pumpScreen(t, BackupScreen(deps: h.deps));
    await t.tap(find.text('JSON backup'));
    await h.run(t, () async {});
    final f = h.io.saved['patty-backup-2026-11-22.json']!;
    expect(utf8.decode(f), contains('"format":"patty-backup"'));
    expect(find.textContaining('Backup ready'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('BAK-13 a passphrase makes the JSON unreadable', (t) async {
    final h = AppHarness();
    await h.run(t, () async {
      await h.repoH.repo.createWater(250);
    });
    await h.pumpScreen(t, BackupScreen(deps: h.deps));
    await t.enterText(find.byType(TextField), 'secret');
    await t.tap(find.text('JSON backup'));
    await t.runAsync(() async {
      for (var i = 0; i < 200 && h.io.saved.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await h.run(t, () async {});
    final f = h.io.saved['patty-backup-2026-11-22.json']!;
    expect(utf8.decode(f), contains('patty-backup-encrypted'));
    expect(find.textContaining('Protected backup ready'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('BAK-13 restore asks first, then replaces the data', (t) async {
    final src = AppHarness();
    await src.run(t, () async {
      await src.repoH.repo.createWater(777);
    });
    late Uint8List file;
    await src.run(t, () async {
      file = Uint8List.fromList(
        utf8.encode(await src.deps.backup.exportJson()),
      );
    });
    final h = AppHarness();
    h.io.toPick = file;
    await h.run(t, () async {
      await h.repoH.repo.createWater(100);
    });
    await h.pumpScreen(t, BackupScreen(deps: h.deps));
    await _tap(t, find.text('Restore from a backup'));
    await h.run(t, () async {});
    expect(find.text('Replace all data?'), findsOneWidget);
    // Nothing changed yet.
    var w = await t.runAsync(
      () => h.repoH.db.customSelect('SELECT ml FROM water_log').get(),
    );
    expect(w!.map((r) => r.data['ml']), [100]);
    await t.tap(find.text('Replace'));
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    w = await t.runAsync(
      () => h.repoH.db.customSelect('SELECT ml FROM water_log').get(),
    );
    expect(w!.map((r) => r.data['ml']), [777]);
    expect(find.textContaining('Restored'), findsOneWidget);
    await h.close(t);
    await src.close(t);
  });

  testWidgets('BAK-13 a bad file reports a reason and changes nothing', (
    t,
  ) async {
    final h = AppHarness();
    h.io.toPick = Uint8List.fromList(utf8.encode('hello'));
    await h.run(t, () async {
      await h.repoH.repo.createWater(100);
    });
    await h.pumpScreen(t, BackupScreen(deps: h.deps));
    await _tap(t, find.text('Restore from a backup'));
    await t.tap(find.text('Replace'));
    await t.pump();
    await h.run(t, () async {});
    await h.run(t, () async {});
    expect(find.textContaining('not a Patty backup'), findsWidgets);
    final w = await t.runAsync(
      () => h.repoH.db.customSelect('SELECT ml FROM water_log').get(),
    );
    expect(w, hasLength(1));
    await h.close(t);
  });

  testWidgets(
    'BAK-15 delete all asks, says it cannot be undone, then deletes',
    (t) async {
      final h = AppHarness();
      await h.run(t, () async {
        await h.repoH.repo.createWater(100);
      });
      await h.pumpScreen(t, BackupScreen(deps: h.deps));
      await _tap(t, find.text('Delete all data'));
      expect(find.textContaining('cannot be undone'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      var w = await t.runAsync(
        () => h.repoH.db.customSelect('SELECT * FROM water_log').get(),
      );
      expect(w, hasLength(1));
      await _tap(t, find.text('Delete all data'));
      await t.tap(find.text('Delete everything'));
      await t.pump();
      await h.run(t, () async {});
      await h.run(t, () async {});
      w = await t.runAsync(
        () => h.repoH.db.customSelect('SELECT * FROM water_log').get(),
      );
      expect(w, isEmpty);
      expect(find.text('All data deleted.'), findsOneWidget);
      await h.close(t);
    },
  );

  testWidgets('BAK-14 Trash restores, deletes forever and empties', (t) async {
    final h = AppHarness();
    late String a, b;
    await h.run(t, () async {
      a = await h.repoH.repo.createWater(111);
      b = await h.repoH.repo.createWater(222);
      await h.repoH.repo.createWater(333);
      await h.repoH.repo.softDelete(a);
      await h.repoH.repo.softDelete(b);
    });
    await h.pumpScreen(t, TrashScreen(deps: h.deps));
    await h.run(t, () async {});
    expect(find.textContaining('111'), findsOneWidget);
    expect(find.textContaining('333'), findsNothing);
    // Restore the first.
    await t.tap(find.byTooltip('Actions for Water').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Restore'));
    await t.pump();
    await h.run(t, () async {});
    var live = await t.runAsync(() => h.repoH.repo.all());
    expect(live, hasLength(2));
    // Empty the rest.
    await _tap(t, find.text('Empty trash'));
    await t.tap(find.text('Empty trash').last);
    await t.pump();
    await h.run(t, () async {});
    expect(find.text('Trash is empty.'), findsOneWidget);
    await h.close(t);
  });

  testWidgets('BAK-13 Settings opens Backup and Trash', (t) async {
    final h = AppHarness();
    await h.pump(t);
    await t.tap(find.text('Settings'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Backup and export'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Restore from a backup'), findsOneWidget);
    await t.pageBack();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Trash'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Deleted logs are removed for good after 30 days.'),
      findsOneWidget,
    );
    await h.close(t);
  });
}
