import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Small caps label above content.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: Theme.of(context).textTheme.labelSmall);
}

/// A large measurement with an optional unit.
class BigNumber extends StatelessWidget {
  const BigNumber(this.value, {super.key, this.unit, this.small = false});
  final String value;
  final String? unit;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '$value ${unit ?? ''}'.trim(),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: value,
              style: small ? t.headlineMedium : t.displayMedium,
            ),
            if (unit != null)
              TextSpan(
                text: ' $unit',
                style: t.bodyMedium?.copyWith(color: context.tokens.ink3),
              ),
          ],
        ),
      ),
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key});
  @override
  Widget build(BuildContext context) =>
      Divider(color: context.tokens.hairline, height: 1, thickness: 1);
}

/// Thin progress rule, 0..1.
class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.semanticLabel});
  final double value;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Semantics(
      label: semanticLabel,
      value: '${(value * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 4,
          backgroundColor: x.hairline,
          color: x.primary,
        ),
      ),
    );
  }
}

/// A hairline-separated list row, 56 high at least.
class PattyRow extends StatelessWidget {
  const PattyRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s),
              child: Row(
                children: [
                  if (leading case final l?) ...[
                    l,
                    const SizedBox(width: Space.m),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: t.bodyLarge),
                        if (subtitle != null)
                          Text(subtitle!, style: t.bodySmall),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
        const Hairline(),
      ],
    );
  }
}

/// Standard scrolling page: caps eyebrow, title, then children.
class PattyPage extends StatelessWidget {
  const PattyPage({
    super.key,
    required this.title,
    this.eyebrow,
    required this.children,
    this.actions,
  });
  final String title;
  final String? eyebrow;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.gutter,
        Space.l,
        Space.gutter,
        Space.xxl,
      ),
      children: [
        if (eyebrow != null) ...[
          Eyebrow(eyebrow!),
          const SizedBox(height: Space.xs),
        ],
        Row(
          children: [
            Expanded(child: Text(title, style: t.headlineMedium)),
            ...?actions,
          ],
        ),
        const SizedBox(height: Space.l),
        ...children,
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
    child: Row(
      children: [
        Expanded(child: Eyebrow(text)),
        ?trailing,
      ],
    ),
  );
}

/// A rounded-8 pill button for one-tap actions (quick-add chips).
class QuickChip extends StatelessWidget {
  const QuickChip(
    this.label, {
    super.key,
    required this.onTap,
    this.selected = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final x = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            decoration: BoxDecoration(
              color: selected ? x.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: selected ? x.primary : x.hairline),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: selected ? x.onPrimary : x.ink),
            ),
          ),
        ),
      ),
    );
  }
}
