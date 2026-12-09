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

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final bg = dark ? charcoal : ivory;
  final fg = dark ? inkDark : ink;
  final primary = dark ? forestDark : forest;
  final x = dark ? PattyColors.dark : PattyColors.light;

  final scheme = ColorScheme(
    brightness: b,
    primary: primary,
    onPrimary: dark ? onForestDark : ivory,
    secondary: x.sage,
    onSecondary: fg,
    surface: bg,
    onSurface: fg,
    surfaceContainerHighest: x.paper,
    outline: x.hairline,
    outlineVariant: x.hairline,
    error: const Color(0xFFB3412F),
    onError: Colors.white,
  );

  final text = TextTheme(
    displayLarge: _manrope(56, 800, fg, h: 1.0, ls: -1.5),
    displayMedium: _manrope(40, 800, fg, h: 1.05, ls: -1),
    headlineMedium: _manrope(28, 800, fg, h: 1.15, ls: -0.5),
    titleLarge: _manrope(20, 700, fg, h: 1.25),
    titleMedium: _manrope(16, 700, fg, h: 1.3),
    bodyLarge: _inter(16, 400, fg, h: 1.5),
    bodyMedium: _inter(14, 400, fg, h: 1.5),
    bodySmall: _inter(12, 400, x.ink3, h: 1.4),
    labelLarge: _inter(14, 600, fg),
    // Eyebrow: small caps label, 0.12em tracking.
    labelSmall: _inter(11, 600, x.ink3, ls: 1.32),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    textTheme: text,
    extensions: [x],
    dividerTheme: DividerThemeData(color: x.hairline, thickness: 1, space: 1),
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: fg,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: bg,
      elevation: 0,
      indicatorColor: x.sageTint,
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(_inter(11, 600, x.ink2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: _inter(14, 600, fg),
      ),
    ),
  );
}
