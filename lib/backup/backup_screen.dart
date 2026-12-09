import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import 'backup_service.dart';

/// Export everything, restore a backup, or delete all data.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _pass = TextEditingController();
  String? _message;
  bool _busy = false;

  AppDeps get deps => widget.deps;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String> Function() job) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final m = await job();
      if (mounted) setState(() => _message = m);
    } on BackupException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'That did not work. Nothing was changed.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() => _run(() async {
    final pass = _pass.text;
    final settings = deps.settings.toJson();
    final Uint8List bytes;
    if (pass.isEmpty) {
      bytes = Uint8List.fromList(
        utf8.encode(await deps.backup.exportJson(settings: settings)),
      );
    } else {
      bytes = await deps.backup.exportEncrypted(pass, settings: settings);
    }
    await deps.io.saveFile('patty-backup-${deps.today}.json', bytes);
    return pass.isEmpty
        ? 'Backup ready. Anyone with the file can read it.'
        : 'Protected backup ready. Keep the passphrase: it cannot be recovered.';
  });

  Future<void> _exportZip() => _run(() async {
    final bytes = await deps.backup.exportZip(settings: deps.settings.toJson());
    await deps.io.saveFile('patty-backup-${deps.today}.zip', bytes);
    return 'Package ready. It is not passphrase-protected.';
  });

  Future<void> _exportCsv() => _run(() async {
    final bytes = await deps.backup.exportCsvZip();
    await deps.io.saveFile('patty-spreadsheets-${deps.today}.zip', bytes);
    return 'Spreadsheets ready.';
  });

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<String?> _askPassphrase() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Passphrase'),
        content: TextField(
          controller: c,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Backup passphrase'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  Future<void> _restore() async {
    final bytes = await deps.io.pickFile();
    if (bytes == null || !mounted) return;
    final ok = await _confirm(
      'Replace all data?',
      'Restoring replaces everything on this device with the backup. '
          'This cannot be undone.',
      'Replace',
    );
    if (!ok || !mounted) return;
    await _run(() async {
      String? pass;
      while (true) {
        try {
          final r = await deps.backup.restoreBytes(bytes, passphrase: pass);
          if (r.settings != null) await deps.settings.restoreFrom(r.settings!);
          await deps.reminders.syncAll();
          return 'Restored ${r.rows} records.';
        } on BackupException catch (e) {
          if (e.kind != BackupError.needsPassphrase &&
              e.kind != BackupError.wrongPassphrase) {
            rethrow;
          }
          if (!mounted) return e.message;
          pass = await _askPassphrase();
          if (pass == null) return e.message;
        }
      }
    });
  }

  Future<void> _deleteAll() async {
    final ok = await _confirm(
      'Delete all data?',
      'This permanently deletes every log, goal and habit on this device '
          'and resets your settings. It cannot be undone. Export a backup '
          'first if you want to keep anything.',
      'Delete everything',
    );
    if (!ok || !mounted) return;
    await _run(() async {
      await deps.backup.deleteAll();
      await deps.settings.reset();
      await deps.reminders.syncAll();
      return 'All data deleted.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final x = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup and export')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.gutter),
          children: [
            Text(
              'Your data stays on this device. These files go only where you '
              'send them.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: Space.l),
            const Eyebrow('Export'),
            const SizedBox(height: Space.s),
            TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Passphrase for JSON backup (optional)',
              ),
            ),
            PattyRow(
              title: 'JSON backup',
              subtitle: 'Everything, restorable. Uses the passphrase if set.',
              onTap: _busy ? null : _exportJson,
            ),
            PattyRow(
              title: 'ZIP package',
              subtitle: 'Backup plus spreadsheets in one file.',
              onTap: _busy ? null : _exportZip,
            ),
            PattyRow(
              title: 'Spreadsheets (CSV)',
              subtitle: 'One file per tracker, for analysis.',
              onTap: _busy ? null : _exportCsv,
            ),
            const SectionTitle('Restore'),
            PattyRow(
              title: 'Restore from a backup',
              subtitle: 'JSON, passphrase-protected JSON, or ZIP.',
              onTap: _busy ? null : _restore,
            ),
            const SectionTitle('Delete'),
            PattyRow(
              title: 'Delete all data',
              subtitle: 'Removes everything from this device.',
              onTap: _busy ? null : _deleteAll,
            ),
            if (_message != null) ...[
              const SizedBox(height: Space.l),
              Semantics(
                liveRegion: true,
                child: Text(
                  _message!,
                  style: t.bodyLarge?.copyWith(color: x.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
