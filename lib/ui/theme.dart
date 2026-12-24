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
    required this.edge,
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

  /// Rules between rows. Only separates, so it may be faint.
  final Color line;

  /// The outline of something you can press or type in: at least 3 to 1
  /// against [ground] and [fill].
  final Color edge;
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
    edge: Color(0xFF7D80A6),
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
    edge: Color(0xFF7A7EB8),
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

/// The only text sizes in the app. Each step is the last one times the square
/// root of two, the ratio that relates A5 to A4 paper, so every second step
/// doubles: 14, 20, 28, 40, 56, 112. Reading text sits between the first two.
/// Lines are whole multiples of four.
///
/// One family at three weights: 400 to read, 600 to act on, 800 to find.
abstract final class AppType {
  static const family = 'AtkinsonNext';

  /// The one thing a page is about: a parcel's ID, or whether staff are in.
  static const hero = TextStyle(
      fontSize: 112, height: 116 / 112, fontWeight: FontWeight.w800, letterSpacing: -3);
  static const display = TextStyle(
      fontSize: 56, height: 60 / 56, fontWeight: FontWeight.w800, letterSpacing: -1.5);
  static const heading = TextStyle(
      fontSize: 40, height: 44 / 40, fontWeight: FontWeight.w800, letterSpacing: -1);
  static const title = TextStyle(
      fontSize: 28, height: 32 / 28, fontWeight: FontWeight.w800, letterSpacing: -.5);
  static const lead = TextStyle(
      fontSize: 20, height: 24 / 20, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const strong = TextStyle(
      fontSize: 17, height: 24 / 17, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const body = TextStyle(
      fontSize: 17, height: 24 / 17, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const label = TextStyle(
      fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, letterSpacing: 0);
  static const small = TextStyle(
      fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400, letterSpacing: 0);
}

/// Distances, in steps of four. Things that belong together sit closer than
/// things that do not: 4 within a text block, 8 or 12 within a group, 16 inside
/// a surface, 40 between sections.
abstract final class Space {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;

  /// From the edge of the screen to everything on it.
  static const page = 20.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const section = 40.0;
}

/// Corners grow with the thing they belong to.
abstract final class Corner {
  static const tag = 4.0;
  static const control = 12.0;
  static const slip = 16.0;
  static const dialog = 24.0;
}

/// Keyboard users see where they are by a solid ring, never by a tint alone.
WidgetStateProperty<BorderSide?> focusRing(Color color, [BorderSide? rest]) =>
    WidgetStateProperty.resolveWith((states) =>
        states.contains(WidgetState.focused)
            ? BorderSide(color: color, width: 3)
            : rest);

/// An icon button on a surface that keeps its colour in both themes.
ButtonStyle iconOn(Color ink) => IconButton.styleFrom(foregroundColor: ink)
    .copyWith(side: focusRing(ink));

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
    outline: p.edge,
    outlineVariant: p.line,
    error: p.alert,
  );
  final button =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.control));
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: color, width: width),
      );
  final strong = AppType.strong.copyWith(fontFamily: AppType.family);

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
          displayLarge: AppType.display,
          displayMedium: AppType.display,
          displaySmall: AppType.heading,
          headlineLarge: AppType.heading,
          headlineMedium: AppType.title,
          headlineSmall: AppType.title,
          titleLarge: AppType.lead,
          titleMedium: AppType.strong,
          titleSmall: AppType.label,
          bodyLarge: AppType.body,
          bodyMedium: AppType.body,
          bodySmall: AppType.small,
          labelLarge: AppType.strong,
          labelMedium: AppType.label,
          labelSmall: AppType.label,
        )
        .apply(bodyColor: p.ink, displayColor: p.ink),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: Space.x6),
        shape: button,
        textStyle: strong,
        disabledBackgroundColor: p.fill,
        disabledForegroundColor: p.soft,
      ).copyWith(
          side: focusRing(
              brightness == Brightness.light ? Brand.yellow : Brand.navy)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: Space.x4),
        shape: button,
        foregroundColor: p.ink,
        textStyle: strong,
      ).copyWith(
          side: focusRing(p.ink, BorderSide(color: p.edge, width: 1.5))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: p.ink,
        shape: button,
        textStyle: strong,
      ).copyWith(side: focusRing(p.ink)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(side: focusRing(p.ink)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.ground,
      contentPadding: const EdgeInsets.all(Space.x4),
      hintStyle: AppType.body.copyWith(color: p.soft),
      helperStyle: AppType.small.copyWith(color: p.soft),
      errorStyle: AppType.small.copyWith(color: p.alert),
      border: field(p.edge, 1.5),
      enabledBorder: field(p.edge, 1.5),
      disabledBorder: field(p.line, 1.5),
      focusedBorder: field(p.ink, 3),
      errorBorder: field(p.alert, 1.5),
      focusedErrorBorder: field(p.alert, 3),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.light
          ? const Color(0xFF080A2C)
          : const Color(0xFFF3F3FC),
      contentTextStyle: strong.copyWith(
        color: brightness == Brightness.light ? Colors.white : Brand.navy,
      ),
      actionTextColor:
          brightness == Brightness.light ? Brand.yellow : Brand.navy,
      shape: button,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.ground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.dialog)),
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
