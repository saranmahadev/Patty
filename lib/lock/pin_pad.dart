import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// A numeric keypad with dots for the digits entered. Calls [onSubmit] with
/// the PIN; a returned message is shown under the dots.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onSubmit,
    this.submitLabel = 'Continue',
    this.extra,
  });
  final Future<String?> Function(String pin) onSubmit;
  final String submitLabel;

  /// An optional widget beside the 0 key (for the biometric button).
  final Widget? extra;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  String? _error;
  bool _busy = false;

  void _add(String d) {
    if (_pin.length >= 8 || _busy) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _back() {
    if (_pin.isEmpty || _busy) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    if (_pin.length < 4 || _busy) return;
    setState(() => _busy = true);
    final err = await widget.onSubmit(_pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      if (err != null) _pin = '';
    });
  }

  Widget _key(String label, VoidCallback? onTap, {String? semantic}) =>
      Semantics(
        button: true,
        label: semantic ?? label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 64,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: '${_pin.length} digits entered',
          child: SizedBox(
            height: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pin.length; i++)
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: x.ink,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 32,
          child: Center(
            child: _error == null
                ? null
                : Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: t.bodyMedium?.copyWith(color: x.danger),
                    ),
                  ),
          ),
        ),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            children: [
              for (final d in row) Expanded(child: _key(d, () => _add(d))),
            ],
          ),
        Row(
          children: [
            Expanded(child: widget.extra ?? const SizedBox(height: 64)),
            Expanded(child: _key('0', () => _add('0'))),
            Expanded(child: _key('⌫', _back, semantic: 'Delete last digit')),
          ],
        ),
        const SizedBox(height: Space.m),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _pin.length >= 4 && !_busy ? _submit : null,
            child: Text(widget.submitLabel),
          ),
        ),
      ],
    );
  }
}
