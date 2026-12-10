import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../domain/log.dart' show parseDay;
import '../domain/units.dart';
import 'photo_picker.dart';
import 'photo_service.dart';

/// Photos picked before the log exists. They are attached on save.
class PhotoController extends ChangeNotifier {
  final List<Uint8List> pending = [];

  void add(Uint8List b) {
    pending.add(b);
    notifyListeners();
  }

  /// Attaches every pending photo to [logId].
  Future<void> attachTo(PhotoService photos, String logId) async {
    for (final b in List.of(pending)) {
      await photos.add(logId, b);
    }
    pending.clear();
  }
}

/// "Add photo": asks for the camera or the gallery. With a [logId] the photo
/// is attached at once; otherwise it waits in [controller] for the save.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.deps,
    required this.controller,
    this.logId,
  });
  final AppDeps deps;
  final PhotoController controller;
  final String? logId;

  Future<void> _choose(BuildContext context) async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      backgroundColor: context.tokens.ground,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheet, PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheet, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;
    final bytes = await deps.picker.pick(source);
    if (bytes == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      if (logId != null) {
        await deps.photos.add(logId!, bytes);
      } else {
        controller.add(bytes);
      }
    } on FormatException {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('That file could not be used as a photo.'),
        ),
      );
    } on ArgumentError {
      messenger?.showSnackBar(
        const SnackBar(content: Text('A log can have up to four photos.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final n = controller.pending.length;
      return Row(
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add photo'),
            onPressed: () => _choose(context),
          ),
          if (n > 0) ...[
            const SizedBox(width: Space.m),
            Text(
              n == 1 ? '1 photo added' : '$n photos added',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      );
    },
  );
}

/// A thumbnail. Lists never load the full-size photo.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({
    super.key,
    required this.deps,
    required this.attachment,
    this.size = 88,
    this.onTap,
    this.label = 'Photo',
  });
  final AppDeps deps;
  final Attachment attachment;
  final double size;
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: size,
            height: size,
            child: FutureBuilder<Uint8List?>(
              future: deps.photos.read(attachment.id, thumb: true),
              builder: (context, snap) => snap.data == null
                  ? ColoredBox(color: x.sageTint)
                  : Image.memory(
                      snap.data!,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      cacheWidth: (size * 3).round(),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

String photoCaption(AppDeps deps, ProgressPhoto p) {
  final imp = deps.settings.imperial;
  final w = Units.num1(Units.kgToDisplay(p.kg, imperial: imp));
  return '${DateFormat('d MMM yyyy').format(parseDay(p.localDay))} · '
      '$w ${Units.weightUnit(imp)}';
}

/// One photo at full size, with the option to remove it.
class PhotoViewerScreen extends StatelessWidget {
  const PhotoViewerScreen({
    super.key,
    required this.deps,
    required this.attachment,
    required this.caption,
  });
  final AppDeps deps;
  final Attachment attachment;
  final String caption;

  Future<void> _remove(BuildContext context) async {
    final ok =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Remove this photo?'),
            content: const Text('The photo is deleted from this phone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    await deps.photos.remove(attachment.id);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(caption)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: FutureBuilder<Uint8List?>(
              future: deps.photos.read(attachment.id),
              builder: (context, snap) => snap.data == null
                  ? const SizedBox()
                  : InteractiveViewer(
                      child: Center(child: Image.memory(snap.data!)),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Space.gutter),
            child: TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove photo'),
              onPressed: () => _remove(context),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The Body screen's strip of progress photos, with Compare.
class ProgressPhotosSection extends StatelessWidget {
  const ProgressPhotosSection({super.key, required this.deps});
  final AppDeps deps;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ProgressPhoto>>(
    stream: deps.photos.watchProgress(),
    builder: (context, snap) {
      final list = snap.data ?? const <ProgressPhoto>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            'Progress photos',
            trailing: list.length >= 2
                ? TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ComparePhotosScreen(deps: deps, photos: list),
                      ),
                    ),
                    child: const Text('Compare'),
                  )
                : null,
          ),
          if (list.isEmpty)
            Text(
              'Add a photo when you log your weight.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            SizedBox(
              height: 88,
              child: ListView.separated(
                key: const Key('progress-strip'),
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.s),
                itemBuilder: (context, i) => PhotoThumb(
                  deps: deps,
                  attachment: list[i].photo,
                  label: 'Progress photo ${photoCaption(deps, list[i])}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PhotoViewerScreen(
                        deps: deps,
                        attachment: list[i].photo,
                        caption: photoCaption(deps, list[i]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Two progress photos side by side, with their dates and weights.
class ComparePhotosScreen extends StatefulWidget {
  const ComparePhotosScreen({
    super.key,
    required this.deps,
    required this.photos,
  });
  final AppDeps deps;

  /// Newest first.
  final List<ProgressPhoto> photos;
  @override
  State<ComparePhotosScreen> createState() => _ComparePhotosScreenState();
}

class _ComparePhotosScreenState extends State<ComparePhotosScreen> {
  late ProgressPhoto _before = widget.photos.last;
  late ProgressPhoto _after = widget.photos.first;

  Future<ProgressPhoto?> _pick(String title) => showDialog<ProgressPhoto>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(title),
      children: [
        for (final p in widget.photos)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, p),
            child: Text(photoCaption(widget.deps, p)),
          ),
      ],
    ),
  );

  Widget _panel(
    String label,
    ProgressPhoto p,
    String change,
    ValueChanged<ProgressPhoto> set,
  ) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: Space.s),
        AspectRatio(
          aspectRatio: 3 / 4,
          child: FutureBuilder<Uint8List?>(
            future: widget.deps.photos.read(p.photo.id),
            builder: (context, snap) => snap.data == null
                ? ColoredBox(color: context.tokens.sageTint)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(snap.data!, fit: BoxFit.cover),
                  ),
          ),
        ),
        const SizedBox(height: Space.s),
        Text(
          photoCaption(widget.deps, p),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        TextButton(
          onPressed: () async {
            final v = await _pick(change);
            if (v != null) set(v);
          },
          child: Text(change),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Compare')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Space.gutter),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _panel(
                'Before',
                _before,
                'Change first photo',
                (v) => setState(() => _before = v),
              ),
              const SizedBox(width: Space.m),
              _panel(
                'After',
                _after,
                'Change second photo',
                (v) => setState(() => _after = v),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
