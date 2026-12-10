import 'package:material_ui/material_ui.dart';

/// Asks for a number. Returns null if cancelled or not a positive number
/// (unless [allowZero]).
Future<double?> promptNumber(
  BuildContext context, {
  required String title,
  required String label,
  String? initial,
  bool allowZero = false,
}) async {
  final c = TextEditingController(text: initial);
  final v = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final n = double.tryParse(c.text.trim().replaceAll(',', '.'));
            Navigator.pop(ctx, n);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (v == null || v < 0 || (v == 0 && !allowZero)) return null;
  return v;
}

/// Asks for a line of text; null if cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String label,
  String? initial,
  String? hint,
}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

String clock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';
