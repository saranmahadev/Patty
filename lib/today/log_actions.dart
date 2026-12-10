import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/log.dart';
import '../domain/summary.dart';
import 'capture_sheet.dart';

/// Tap on a logged row: edit (if that tracker supports it) or delete.
/// Delete goes to Trash and can be undone straight away.
Future<void> openLogActions(BuildContext context, AppDeps deps, Log l) {
  final d = describeLog(l, imperial: deps.settings.imperial);
  final canEdit = editors.containsKey(l.type);
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.tokens.ground,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Space.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.title, style: Theme.of(sheet).textTheme.titleLarge),
            Text(d.detail, style: Theme.of(sheet).textTheme.bodyMedium),
            const SizedBox(height: Space.m),
            if (canEdit)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(sheet);
                  editors[l.type]!(context, deps, l);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () async {
                Navigator.pop(sheet);
                await deps.repo.softDelete(l.id);
                messenger
                  ..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('${d.title} deleted'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => deps.repo.restore(l.id),
                      ),
                    ),
                  );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
