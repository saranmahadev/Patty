import 'package:material_ui/material_ui.dart';

/// Quiet Precision tokens. Screens never write a colour: they read these.
/// See specs/01-design-system.md.
@immutable
class PattyTokens extends ThemeExtension<PattyTokens> {
  const PattyTokens({
    required this.ground,
    required this.paper,
    required this.hairline,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.primary,
    required this.onPrimary,
    required this.sage,
    required this.sageTint,
    required this.danger,
    required this.chart,
  });

  final Color ground, paper, hairline, ink, ink2, ink3;
  final Color primary, onPrimary, sage, sageTint, danger;

  /// Series colours for charts, in order of use.
  final List<Color> chart;

  static const standard = PattyTokens(
    ground: Color(0xFFFAF7F0),
    paper: Color(0xFFF1EDE1),
    hairline: Color(0xFFE2DCCB),
    ink: Color(0xFF1A1F19),
    ink2: Color(0xFF4F564D),
    ink3: Color(0xFF686E64),
    primary: Color(0xFF1F4D3A),
    onPrimary: Color(0xFFFAF7F0),
    sage: Color(0xFFA9BBA3),
    sageTint: Color(0xFFE3EADB),
    danger: Color(0xFFB3412F),
    chart: [Color(0xFF1F4D3A), Color(0xFFA9BBA3), Color(0xFF8A7A52)],
  );

  static const dark = PattyTokens(
    ground: Color(0xFF111512),
    paper: Color(0xFF1A201B),
    hairline: Color(0xFF2C342D),
    ink: Color(0xFFEDEAE1),
    ink2: Color(0xFFBDBBB1),
    ink3: Color(0xFF9A9D92),
    primary: Color(0xFF86BC97),
    onPrimary: Color(0xFF0E1A12),
    sage: Color(0xFF5E7A63),
    sageTint: Color(0xFF223028),
    danger: Color(0xFFE0806E),
    chart: [Color(0xFF86BC97), Color(0xFF5E7A63), Color(0xFFC2B27C)],
  );

  @override
  PattyTokens copyWith() => this;

  @override
  PattyTokens lerp(ThemeExtension<PattyTokens>? other, double t) => this;
}

extension TokensX on BuildContext {
  PattyTokens get tokens => Theme.of(this).extension<PattyTokens>()!;
}

/// 4pt spacing scale.
class Space {
  static const double xs = 4, s = 8, m = 16, l = 24, xl = 32, xxl = 48;
  static const double gutter = 20;
}
