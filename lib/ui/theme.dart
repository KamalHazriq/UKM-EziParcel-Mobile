import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Brand colours, taken from the UKM crest and the original 2024 app.
abstract final class Brand {
  static const navy = Color(0xFF0D1282);
  static const yellow = Color(0xFFF0DE36);
  static const red = Color(0xFFC4161C);
  static const green = Color(0xFF0B7A43);
}

/// A flat field of colour and the ink that goes on it.
class Field {
  const Field(this.ground, this.ink, this.soft);

  final Color ground;
  final Color ink;

  /// Secondary text, and the unfilled part of the progress ribbon.
  final Color soft;

  /// Needs you: ready to collect.
  static const ready =
      Field(Brand.yellow, Brand.navy, Color(0xFF3B3E78));
}

/// Colours that change between the light and dark theme.
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.ground,
    required this.fill,
    required this.ink,
    required this.soft,
    required this.line,
    required this.alert,
    required this.booked,
    required this.collected,
    required this.open,
    required this.closed,
  });

  final Color ground;
  final Color fill;
  final Color ink;
  final Color soft;
  final Color line;
  final Color alert;
  final Field booked;
  final Field collected;
  final Field open;
  final Field closed;

  Field get ready => Field.ready;

  static const light = Palette(
    ground: Colors.white,
    fill: Color(0xFFF2F2F5),
    ink: Brand.navy,
    soft: Color(0xFF55587F),
    line: Color(0x290D1282),
    alert: Brand.red,
    booked: Field(Brand.navy, Colors.white, Color(0xFFC5C8F2)),
    collected: Field(Color(0xFFE6E6EC), Brand.navy, Color(0xFF55587F)),
    open: Field(Brand.green, Colors.white, Color(0xFFD5F2E1)),
    closed: Field(Brand.red, Colors.white, Color(0xFFFFDEDD)),
  );

  static const dark = Palette(
    ground: Color(0xFF080A2C),
    fill: Color(0xFF15184A),
    ink: Color(0xFFF3F3FC),
    soft: Color(0xFFAEB1DC),
    line: Color(0x33FFFFFF),
    alert: Color(0xFFFF8A85),
    booked: Field(Color(0xFF2A31C4), Colors.white, Color(0xFFD3D5FA)),
    collected: Field(Color(0xFF1E2158), Color(0xFFF3F3FC), Color(0xFFAEB1DC)),
    open: Field(Brand.green, Colors.white, Color(0xFFD5F2E1)),
    closed: Field(Brand.red, Colors.white, Color(0xFFFFDEDD)),
  );

  /// The original design has no palette of its own but shares a few widgets.
  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>() ?? light;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) => t < 0.5 ? this : other ?? this;
}

/// One family, used at three weights and at very different sizes.
abstract final class AppType {
  static const family = 'AtkinsonNext';

  static const heading = TextStyle(
      fontSize: 40, height: 1.04, fontWeight: FontWeight.w800, letterSpacing: -1);
  static const title = TextStyle(
      fontSize: 26, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -.4);
  static const strong = TextStyle(
      fontSize: 17, height: 1.35, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const body = TextStyle(
      fontSize: 17, height: 1.45, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const small = TextStyle(
      fontSize: 15, height: 1.4, fontWeight: FontWeight.w400, letterSpacing: 0);
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.light ? Palette.light : Palette.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.navy,
    brightness: brightness,
  ).copyWith(
    primary: brightness == Brightness.light ? Brand.navy : Brand.yellow,
    onPrimary: brightness == Brightness.light ? Colors.white : Brand.navy,
    surface: p.ground,
    onSurface: p.ink,
    onSurfaceVariant: p.soft,
    outline: p.line,
    outlineVariant: p.line,
    error: p.alert,
  );
  final button = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: AppType.family,
    // Browsers on a laptop would otherwise shrink every touch target.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: p.ground,
    extensions: [p],
    splashFactory: InkRipple.splashFactory,
    textTheme: Typography.material2021()
        .englishLike
        .apply(fontFamily: AppType.family)
        .copyWith(
            bodyLarge: AppType.body, bodyMedium: AppType.body, bodySmall: AppType.small)
        .apply(bodyColor: p.ink, displayColor: p.ink),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: button,
        textStyle: AppType.strong.copyWith(fontFamily: AppType.family),
        disabledBackgroundColor: p.fill,
        disabledForegroundColor: p.soft,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: button,
        foregroundColor: p.ink,
        side: BorderSide(color: p.line, width: 1.5),
        textStyle: AppType.strong.copyWith(fontFamily: AppType.family),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: p.ink,
        textStyle: AppType.strong.copyWith(fontFamily: AppType.family),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      labelStyle: AppType.body.copyWith(color: p.soft),
      helperStyle: AppType.small.copyWith(color: p.soft),
      errorStyle: AppType.small.copyWith(color: p.alert),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.ink, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.light
          ? const Color(0xFF080A2C)
          : const Color(0xFFF3F3FC),
      contentTextStyle: AppType.strong.copyWith(
        fontFamily: AppType.family,
        color: brightness == Brightness.light ? Colors.white : Brand.navy,
      ),
      actionTextColor:
          brightness == Brightness.light ? Brand.yellow : Brand.navy,
      shape: button,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.ground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle:
          AppType.title.copyWith(fontFamily: AppType.family, color: p.ink),
      contentTextStyle:
          AppType.body.copyWith(fontFamily: AppType.family, color: p.ink),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    }),
  );
}
