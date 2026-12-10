import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart';
import '../domain/summary.dart';

/// Deleted logs wait here for 30 days. Restore one, remove it for good, or
/// empty the trash.
class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key, required this.deps});
  final AppDeps deps;

  Future<void> _empty(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty trash?'),
        content: const Text('These logs will be deleted for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Empty trash'),
          ),
        ],
      ),
    );
    if (ok == true) await deps.repo.emptyTrash();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trash')),
    body: SafeArea(
      child: StreamBuilder<List<Log>>(
        stream: deps.repo.watchTrash(),
        builder: (context, snap) {
          final logs = snap.data ?? const <Log>[];
          final t = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(Space.gutter),
            children: [
              Text(
                'Deleted logs are removed for good after 30 days.',
                style: t.bodyMedium,
              ),
              const SizedBox(height: Space.m),
              if (logs.isEmpty)
                Text('Trash is empty.', style: t.bodyLarge)
              else ...[
                for (final l in logs)
                  Builder(
                    builder: (context) {
                      final d = describeLog(
                        l,
                        imperial: deps.settings.imperial,
                      );
                      return PattyRow(
                        title: d.title,
                        subtitle: '${l.localDay} · ${d.detail}',
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Actions for ${d.title}',
                          onSelected: (v) async {
                            if (v == 'restore') {
                              await deps.repo.restore(l.id);
                            } else {
                              await deps.repo.deletePermanently(l.id);
                              await deps.photos.sweep();
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text('Restore'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete forever'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: Space.l),
                OutlinedButton(
                  onPressed: () => _empty(context),
                  child: const Text('Empty trash'),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}
