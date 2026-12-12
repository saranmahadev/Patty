import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app/deps.dart';
import '../design/tokens.dart';
import '../domain/age.dart';
import '../photos/photo_picker.dart';

/// A round avatar: the photo if there is one, else the name's first letter.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, this.bytes, this.name, this.size = 56});
  final Uint8List? bytes;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: 'Profile photo',
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: t.sageTint,
          image: bytes == null
              ? null
              : DecorationImage(image: MemoryImage(bytes!), fit: BoxFit.cover),
        ),
        child: bytes != null
            ? null
            : Text(
                initialOf(name),
                key: const Key('avatar-initial'),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: t.primary, fontSize: size * 0.42),
              ),
      ),
    );
  }
}

/// The saved profile photo, following the settings.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.deps, this.size = 56});
  final AppDeps deps;
  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: deps.settings,
    builder: (context, _) {
      final s = deps.settings;
      if (!s.hasAvatar) return AvatarCircle(name: s.name, size: size);
      return FutureBuilder<Uint8List?>(
        key: ValueKey(s.avatarVersion),
        future: deps.photos.readAvatar(),
        builder: (context, snap) =>
            AvatarCircle(bytes: snap.data, name: s.name, size: size),
      );
    },
  );
}

/// What the person chose in the photo sheet.
class AvatarEdit {
  const AvatarEdit.set(Uint8List this.bytes) : remove = false;
  const AvatarEdit.remove() : bytes = null, remove = true;
  final Uint8List? bytes;
  final bool remove;
}

/// Take a photo, choose one, or remove the current one. The system camera and
/// gallery apps hand the picture back, so no camera permission is needed.
Future<AvatarEdit?> chooseAvatar(
  BuildContext context, {
  required PhotoPicker picker,
  required bool hasPhoto,
}) => showModalBottomSheet<AvatarEdit>(
  context: context,
  builder: (sheet) {
    Future<void> pick(PhotoSource source) async {
      final bytes = await picker.pick(source);
      if (sheet.mounted) {
        Navigator.of(sheet).pop(bytes == null ? null : AvatarEdit.set(bytes));
      }
    }

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => pick(PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => pick(PhotoSource.gallery),
          ),
          if (hasPhoto)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove photo'),
              onTap: () => Navigator.of(sheet).pop(const AvatarEdit.remove()),
            ),
        ],
      ),
    );
  },
);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

int _daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

/// Three pickers (day, month, year) in a bottom sheet. Returns "yyyy-mm-dd",
/// or null if dismissed. Done with no change returns the starting date.
Future<String?> pickBirthDate(
  BuildContext context, {
  String? initial,
  required String today,
}) {
  final now = DateTime.parse(today);
  final start =
      DateTime.tryParse(initial ?? '') ?? DateTime(now.year - 30, 1, 1);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _BirthSheet(start: start, today: today),
  );
}

class _BirthSheet extends StatefulWidget {
  const _BirthSheet({required this.start, required this.today});
  final DateTime start;
  final String today;

  @override
  State<_BirthSheet> createState() => _BirthSheetState();
}

class _BirthSheetState extends State<_BirthSheet> {
  late int _d = widget.start.day, _m = widget.start.month;
  late int _y = widget.start.year;
  late final _maxYear = DateTime.parse(widget.today).year;
  late final _cd = ScrollController(initialScrollOffset: (_d - 1) * 44.0);
  late final _cm = ScrollController(initialScrollOffset: (_m - 1) * 44.0);
  late final _cy = ScrollController(
    initialScrollOffset: (_maxYear - _y) * 44.0,
  );

  @override
  void dispose() {
    _cd.dispose();
    _cm.dispose();
    _cy.dispose();
    super.dispose();
  }

  String get _value {
    final d = _d.clamp(1, _daysIn(_y, _m));
    return '${_y.toString().padLeft(4, '0')}-'
        '${_m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
  }

  Widget _column({
    required String label,
    required ScrollController controller,
    required int count,
    required int selected, // index
    required String Function(int) text,
    required Key Function(int) keyOf,
    required void Function(int) pick,
  }) {
    final t = context.tokens;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          SizedBox(
            height: 176,
            child: ListView.builder(
              controller: ScrollController(
                initialScrollOffset: selected * 44.0,
              ),
              itemExtent: 44,
              itemCount: count,
              itemBuilder: (_, i) => InkWell(
                key: keyOf(i),
                onTap: () => setState(() => pick(i)),
                child: Container(
                  alignment: Alignment.center,
                  color: i == selected ? t.sageTint : null,
                  child: Text(
                    text(i),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: i == selected ? FontWeight.w700 : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxYear = _maxYear;
    final days = _daysIn(_y, _m);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Space.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Date of birth',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                _column(
                  label: 'Day',
                  controller: _cd,
                  count: days,
                  selected: _d.clamp(1, days) - 1,
                  text: (i) => '${i + 1}',
                  keyOf: (i) => Key('dob-day-${i + 1}'),
                  pick: (i) => _d = i + 1,
                ),
                _column(
                  label: 'Month',
                  controller: _cm,
                  count: 12,
                  selected: _m - 1,
                  text: (i) => _months[i],
                  keyOf: (i) => Key('dob-month-${i + 1}'),
                  pick: (i) => _m = i + 1,
                ),
                _column(
                  label: 'Year',
                  controller: _cy,
                  count: maxYear - 1900 + 1,
                  selected: maxYear - _y,
                  text: (i) => '${maxYear - i}',
                  keyOf: (i) => Key('dob-year-${maxYear - i}'),
                  pick: (i) => _y = maxYear - i,
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            FilledButton(
              key: const Key('dob-done'),
              onPressed: validBirthDate(_value, widget.today)
                  ? () => Navigator.of(context).pop(_value)
                  : null,
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
