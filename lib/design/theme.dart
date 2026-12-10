import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

TextStyle _manrope(double size, double w, Color c, {double? h, double? ls}) =>
    TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      height: h,
      letterSpacing: ls,
      color: c,
      fontVariations: [FontVariation('wght', w)],
    );

TextStyle _inter(double size, double w, Color c, {double? h, double? ls}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: h,
      letterSpacing: ls,
      color: c,
      fontVariations: [FontVariation('wght', w)],
    );

ThemeData pattyTheme(Brightness b) {
  final x = b == Brightness.dark ? PattyTokens.dark : PattyTokens.standard;
  final scheme = ColorScheme(
    brightness: b,
    primary: x.primary,
    onPrimary: x.onPrimary,
    secondary: x.sage,
    onSecondary: x.ink,
    surface: x.ground,
    onSurface: x.ink,
    surfaceContainerHighest: x.paper,
    outline: x.hairline,
    outlineVariant: x.hairline,
    error: x.danger,
    onError: x.ground,
  );
  final text = TextTheme(
    displayLarge: _manrope(56, 800, x.ink, h: 1.0, ls: -1.5),
    displayMedium: _manrope(40, 800, x.ink, h: 1.05, ls: -1),
    headlineMedium: _manrope(28, 800, x.ink, h: 1.15, ls: -0.5),
    titleLarge: _manrope(20, 700, x.ink, h: 1.25),
    titleMedium: _manrope(16, 700, x.ink, h: 1.3),
    bodyLarge: _inter(16, 400, x.ink, h: 1.5),
    bodyMedium: _inter(14, 400, x.ink, h: 1.5),
    bodySmall: _inter(12, 400, x.ink3, h: 1.4),
    labelLarge: _inter(14, 600, x.ink),
    labelSmall: _inter(11, 600, x.ink3, ls: 1.32),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: x.ground,
    textTheme: text,
    extensions: [x],
    dividerTheme: DividerThemeData(color: x.hairline, thickness: 1, space: 1),
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: x.ground,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: x.ink,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: x.ground,
      elevation: 0,
      indicatorColor: x.sageTint,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(_inter(11, 600, x.ink2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: _inter(14, 600, x.ink),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: x.hairline),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: x.primary, width: 2),
      ),
      labelStyle: _inter(12, 500, x.ink3),
    ),
  );
}
