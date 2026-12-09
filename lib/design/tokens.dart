import 'package:material_ui/material_ui.dart';

/// Quiet Precision design tokens. See specs/01-design-system.md.
class PattyColors extends ThemeExtension<PattyColors> {
  const PattyColors({
    required this.paper,
    required this.hairline,
    required this.ink2,
    required this.ink3,
    required this.sage,
    required this.sageTint,
  });

  final Color paper, hairline, ink2, ink3, sage, sageTint;

  static const light = PattyColors(
    paper: Color(0xFFF1EDE1),
    hairline: Color(0xFFE2DCCB),
    ink2: Color(0xFF4F564D),
    ink3: Color(0xFF686E64),
    sage: Color(0xFFA9BBA3),
    sageTint: Color(0xFFE3EADB),
  );

  static const dark = PattyColors(
    paper: Color(0xFF1A201B),
    hairline: Color(0xFF2C342D),
    ink2: Color(0xFFBDBBB1),
    ink3: Color(0xFF9A9D92),
    sage: Color(0xFF5E7A63),
    sageTint: Color(0xFF223028),
  );

  @override
  PattyColors copyWith() => this;

  @override
  PattyColors lerp(ThemeExtension<PattyColors>? other, double t) => this;
}

const ivory = Color(0xFFFAF7F0);
const ink = Color(0xFF1A1F19);
const forest = Color(0xFF1F4D3A);
const charcoal = Color(0xFF111512);
const inkDark = Color(0xFFEDEAE1);
const forestDark = Color(0xFF86BC97);
const onForestDark = Color(0xFF0E1A12);

/// Spacing scale on a 4pt grid.
class Space {
  static const double xs = 4, s = 8, m = 16, l = 24, xl = 32, xxl = 48;
  static const double gutter = 20; // editorial page margin
}
