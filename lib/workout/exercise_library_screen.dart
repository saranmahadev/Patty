import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../data/database.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';

const exerciseCategories = [
  'Legs',
  'Back',
  'Chest',
  'Shoulders',
  'Arms',
  'Core',
  'Glutes',
  'Full body',
];

/// The offline exercise library: search, filter, add your own.
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key, required this.deps});
  final AppDeps deps;
  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  String _q = '';
  String? _cat;

  Future<void> _add() async {
    final name = TextEditingController();
    final equipment = TextEditingController();
    final how = TextEditingController();
    String cat = _cat ?? exerciseCategories.first;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('New exercise'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    for (final c in exerciseCategories)
                      QuickChip(
                        c,
                        selected: cat == c,
                        onTap: () => set(() => cat = c),
                      ),
                  ],
                ),
                TextField(
                  controller: equipment,
                  decoration: const InputDecoration(
                    labelText: 'Equipment (optional)',
                  ),
                ),
                TextField(
                  controller: how,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Instructions (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) return;
                await widget.deps.library.createExercise(
                  name.text,
                  cat,
                  equipment: equipment.text.trim().isEmpty
                      ? null
                      : equipment.text.trim(),
                  instructions: how.text.trim().isEmpty
                      ? null
                      : how.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    // Not disposed here: the dialog is still animating out and uses them.
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Exercise library'),
      actions: [
        IconButton(
          tooltip: 'New exercise',
          icon: const Icon(Icons.add),
          onPressed: _add,
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              Space.s,
              Space.gutter,
              Space.s,
            ),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Row(
              children: [
                QuickChip(
                  'All',
                  selected: _cat == null,
                  onTap: () => setState(() => _cat = null),
                ),
                for (final c in exerciseCategories) ...[
                  const SizedBox(width: Space.s),
                  QuickChip(
                    c,
                    selected: _cat == c,
                    onTap: () => setState(() => _cat = c),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ExerciseRow>>(
              stream: widget.deps.library.watchExercises(
                query: _q,
                category: _cat,
              ),
              builder: (context, snap) {
                final list = snap.data ?? const <ExerciseRow>[];
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      'No exercises found.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  children: [
                    for (final e in list)
                      PattyRow(
                        title: e.name,
                        subtitle: [
                          e.category,
                          if (e.equipment != null) e.equipment!,
                          if (e.custom) 'yours',
                        ].join(' · '),
                        trailing: e.custom
                            ? IconButton(
                                tooltip: 'Delete ${e.name}',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    widget.deps.library.deleteExercise(e.id),
                              )
                            : null,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
