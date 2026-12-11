import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The website has its own design, built from the colours of gym plates.
/// Phones keep theirs. Tests switch this to draw the website.
bool onWeb = kIsWeb;

/// The plate colour of a section on the website: 25 kg red, 20 blue, 15
/// yellow and 10 green.
enum Plate {
  red(Color(0xFFE3241B), Color(0xFFC21A12), Colors.white, Color(0xFFB81A12), Color(0xFFFFDDD9), Color(0xFFFF9A92), Color(0xFF4A1B27)),
  blue(Color(0xFF1C4BE0), Color(0xFF153DC0), Colors.white, Color(0xFF1C4BE0), Color(0xFFDCE5FF), Color(0xFFA3B9FF), Color(0xFF1B2D75)),
  yellow(Color(0xFFFFC800), Color(0xFFF0B400), Color(0xFF0E1230), Color(0xFF755600), Color(0xFFFFF0B5), Color(0xFFFFD84D), Color(0xFF4A3E14)),
  green(Color(0xFF0B8F50), Color(0xFF087A43), Colors.white, Color(0xFF08703D), Color(0xFFCFF0DF), Color(0xFF74E3AC), Color(0xFF10442F));

  const Plate(this.color, this.deep, this.on, this._ink, this._tint, this._inkNight, this._tintNight);
  final Color color, deep, on, _ink, _tint, _inkNight, _tintNight;
  /// Readable as text on a surface.
  Color ink(bool dark) => dark ? _inkNight : _ink;
  Color tint(bool dark) => dark ? _tintNight : _tint;
}

/// Two looks for one app. Light is playful: lilac paper, purple blocks and a
/// yellow button. Dark is the gym floor at night: near-black, red and photos.
/// Screens ask for a role such as [hero] and never for a colour by name.
@immutable
class Look extends ThemeExtension<Look> {
  const Look({
    required this.dark, required this.bg, required this.surface, required this.sunken, required this.line,
    required this.ink, required this.muted, required this.steel,
    required this.accent, required this.accentTint, required this.fill, required this.onFill,
    required this.hero, required this.heroDeep, required this.onHero, required this.pop, required this.onPop,
    required this.photoButton, required this.onPhotoButton,
    required this.tiles, required this.onTile, required this.nav, required this.navInk, required this.navOn, required this.navMark, required this.scan, required this.onScan,
    required this.red, required this.redTint, required this.yellow, required this.yellowTint, required this.yellowInk, required this.green, required this.greenTint,
    required this.protein, required this.carbs, required this.fat,
    required this.display, required this.figure, this.web = false, this.plate = Plate.red,
  });

  final bool web;
  /// Bars and lines in charts.
  Color get chart => !web ? protein : dark ? plate.ink(true) : plate == Plate.yellow ? ink : plate.color;
  /// The section this look belongs to. Only the website uses it.
  final Plate plate;

  final bool dark;
  final Color bg, surface, sunken, line, ink, muted, steel;
  /// [accent] is readable as text on [surface]. [fill] is for buttons.
  final Color accent, accentTint, fill, onFill;
  /// The strong block of colour used once per screen, with [pop] buttons on it.
  final Color hero, heroDeep, onHero, pop, onPop;
  /// The main button when it sits on a photo.
  final Color photoButton, onPhotoButton;
  /// Backgrounds for the small summary tiles, used in order.
  final List<Color> tiles;
  final Color onTile;
  final Color nav, navInk, navOn, navMark, scan, onScan;
  /// [red], [green] and [yellowInk] are readable as text on [surface].
  final Color red, redTint, yellow, yellowTint, yellowInk, green, greenTint;
  final Color protein, carbs, fat;
  /// Display typeface, and how much its size differs from a plain one.
  final String display;
  final double figure;

  static const light = Look(
    dark: false, bg: Color(0xFFF4F0FF), surface: Color(0xFFFFFFFF), sunken: Color(0xFFE8E1FB), line: Color(0xFFDDD4F5),
    ink: Color(0xFF1D1140), muted: Color(0xFF5E5285), steel: Color(0xFF9A8CC4),
    accent: Color(0xFF5A2BE8), accentTint: Color(0xFFE4DCFB), fill: Color(0xFF5A2BE8), onFill: Colors.white,
    hero: Color(0xFF5A2BE8), heroDeep: Color(0xFF3A12B4), onHero: Colors.white, pop: Color(0xFFFFD23F), onPop: Color(0xFF1D1140),
    photoButton: Color(0xFFFFD23F), onPhotoButton: Color(0xFF1D1140),
    tiles: [Color(0xFFFF7A3D), Color(0xFFFFB3D1), Color(0xFFFFD23F), Color(0xFFD9CDFB)], onTile: Color(0xFF1D1140),
    nav: Color(0xFF1D1140), navInk: Color(0xFFB9ABE2), navOn: Colors.white, navMark: Color(0xFFFFD23F), scan: Color(0xFFFF7A3D), onScan: Color(0xFF1D1140),
    red: Color(0xFFB3123A), redTint: Color(0xFFFFE0E6), yellow: Color(0xFFFFD23F), yellowTint: Color(0xFFFFF0BD), yellowInk: Color(0xFF6B4700), green: Color(0xFF0B6B4F), greenTint: Color(0xFFD3F3E5),
    protein: Color(0xFF5A2BE8), carbs: Color(0xFFE0631A), fat: Color(0xFF0E8F86),
    display: 'Unbounded', figure: .72,
  );

  static const night = Look(
    dark: true, bg: Color(0xFF120D0E), surface: Color(0xFF211819), sunken: Color(0xFF382A2B), line: Color(0xFF453637),
    ink: Color(0xFFFFFFFF), muted: Color(0xFFB9ACAD), steel: Color(0xFF8C7C7D),
    accent: Color(0xFFFF6B78), accentTint: Color(0xFF4A1A20), fill: Color(0xFFE0182D), onFill: Colors.white,
    hero: Color(0xFFD3152A), heroDeep: Color(0xFF8E0C1B), onHero: Colors.white, pop: Colors.white, onPop: Color(0xFF1A0F10),
    photoButton: Color(0xFFE0182D), onPhotoButton: Colors.white,
    tiles: [Color(0xFF211819), Color(0xFF211819), Color(0xFF211819), Color(0xFF211819)], onTile: Colors.white,
    nav: Color(0xFF2B2021), navInk: Color(0xFFB9ACAD), navOn: Colors.white, navMark: Color(0x00000000), scan: Color(0xFFE0182D), onScan: Colors.white,
    red: Color(0xFFFFA3AB), redTint: Color(0xFF54242A), yellow: Color(0xFFFF9F1C), yellowTint: Color(0xFF4A3210), yellowInk: Color(0xFFFFC56E), green: Color(0xFF72D9AC), greenTint: Color(0xFF1B4234),
    protein: Color(0xFFF0384C), carbs: Color(0xFFD18A00), fat: Color(0xFF1E9E8C),
    display: 'Teko', figure: 1.2,
  );

  /// The website: chalk and ink, with one plate colour for each section.
  static Look plates(Plate p, {required bool dark}) {
    const ink = Color(0xFF0E1230);
    return Look(
      web: true, plate: p, dark: dark,
      bg: dark ? const Color(0xFF0A0D24) : const Color(0xFFEEF1F6), surface: dark ? const Color(0xFF161B3D) : Colors.white, sunken: dark ? const Color(0xFF262D58) : const Color(0xFFE3E8F1), line: dark ? const Color(0xFF2F3766) : const Color(0xFFD5DCE8),
      ink: dark ? Colors.white : ink, muted: dark ? const Color(0xFFB3BADB) : const Color(0xFF4C5474), steel: dark ? const Color(0xFF7A83B0) : const Color(0xFF8C95B0),
      accent: p.ink(dark), accentTint: p.tint(dark), fill: dark ? const Color(0xFF3F66F0) : ink, onFill: Colors.white,
      hero: dark ? const Color(0xFF1B2150) : ink, heroDeep: ink, onHero: Colors.white, pop: p.color, onPop: p.on,
      photoButton: p.color, onPhotoButton: p.on,
      tiles: [for (final q in [Plate.red, Plate.blue, Plate.yellow, Plate.green]) q.tint(dark)], onTile: dark ? Colors.white : ink,
      nav: ink, navInk: const Color(0xFFB3BADB), navOn: Colors.white, navMark: p.color, scan: p.color, onScan: p.on,
      red: Plate.red.ink(dark), redTint: Plate.red.tint(dark), yellow: const Color(0xFFFFC800), yellowTint: Plate.yellow.tint(dark), yellowInk: Plate.yellow.ink(dark), green: Plate.green.ink(dark), greenTint: Plate.green.tint(dark),
      protein: dark ? const Color(0xFF6C8DFF) : const Color(0xFF1C4BE0), carbs: dark ? const Color(0xFFE0A800) : const Color(0xFFC98500), fat: dark ? const Color(0xFF2BB673) : const Color(0xFF0B8F50),
      display: 'Anybody', figure: .86,
    );
  }

  @override
  Look copyWith() => this;
  @override
  Look lerp(Look? other, double t) => t < .5 ? this : other ?? this;
}

extension ThemeRead on BuildContext {
  Look get c => Theme.of(this).extension<Look>()!;
  TextTheme get t => Theme.of(this).textTheme;
  /// A fixed width that grows with the reader's text size, up to 1.6 times.
  double scaled(double v) => v * (MediaQuery.textScalerOf(this).scale(16) / 16).clamp(1, 1.6);
  /// The display face at a size that looks the same in both looks.
  TextStyle display(double size, {Color? color}) => t.displaySmall!.copyWith(fontSize: size * c.figure, color: color ?? c.ink);
}

/// The website's headline face. [width] runs from 50, very narrow, to 150.
TextStyle wide(double size, {required Color color, double width = 108, double weight = 880, double height = 1}) => TextStyle(
    fontFamily: 'Anybody', fontFamilyFallback: const ['AnybodyRupee', 'Hanken', 'HankenExt'], fontSize: size, height: height, fontWeight: FontWeight.w900,
    fontVariations: [FontVariation('wdth', width), FontVariation('wght', weight)], color: color, letterSpacing: -.2, leadingDistribution: TextLeadingDistribution.even);

abstract final class Gap {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
  static const page = 18.0;
}

abstract final class Corner {
  static double get tile => onWeb ? 14 : 24;
  static double get card => onWeb ? 14 : 22;
  static double get field => onWeb ? 10 : 16;
  static double get thumb => onWeb ? 8 : 14;
  /// The one large block at the top of a page.
  static double get hero => onWeb ? 18 : 30;
}

/// A button like a slab: square-cornered, with a solid lower edge that goes
/// down when it is pressed.
class SlabBorder extends OutlinedBorder {
  const SlabBorder({this.depth = 4, this.edge = const Color(0x40000000), this.radius = 10, super.side});
  final double depth, radius;
  final Color edge;

  RRect _box(Rect r) => RRect.fromRectAndRadius(r, Radius.circular(radius));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_box(rect));
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_box(rect).deflate(side.strokeInset));
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final box = _box(rect);
    if (depth > 0) canvas.drawPath(Path.combine(PathOperation.difference, Path()..addRRect(box.shift(Offset(0, depth))), Path()..addRRect(box)), Paint()..color = edge);
    if (side.style != BorderStyle.none && side.width > 0) canvas.drawRRect(box.deflate(side.width / 2), side.toPaint());
  }

  @override
  SlabBorder copyWith({BorderSide? side}) => SlabBorder(depth: depth, edge: edge, radius: radius, side: side ?? this.side);
  @override
  ShapeBorder scale(double t) => SlabBorder(depth: depth * t, edge: edge, radius: radius * t, side: side.scale(t));
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is SlabBorder ? _mix(a, this, t) : super.lerpFrom(a, t);
  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is SlabBorder ? _mix(this, b, t) : super.lerpTo(b, t);
  static SlabBorder _mix(SlabBorder a, SlabBorder b, double t) =>
      SlabBorder(depth: a.depth + (b.depth - a.depth) * t, edge: Color.lerp(a.edge, b.edge, t)!, radius: a.radius + (b.radius - a.radius) * t, side: BorderSide.lerp(a.side, b.side, t));
  @override
  bool operator ==(Object other) => other is SlabBorder && other.depth == depth && other.edge == edge && other.radius == radius && other.side == side;
  @override
  int get hashCode => Object.hash(depth, edge, radius, side);
}

final _webThemes = <(Brightness, Plate), ThemeData>{};

/// The theme for a section of the website. Elsewhere [plate] changes nothing.
ThemeData buildTheme(Brightness brightness, [Plate plate = Plate.red]) =>
    onWeb ? _webThemes[(brightness, plate)] ??= _theme(brightness, Look.plates(plate, dark: brightness == Brightness.dark)) : _theme(brightness, brightness == Brightness.light ? Look.light : Look.night);

ThemeData _theme(Brightness brightness, Look c) {
  final scheme = ColorScheme.fromSeed(seedColor: c.fill, brightness: brightness).copyWith(
    primary: c.fill, onPrimary: c.onFill, primaryContainer: c.accentTint, onPrimaryContainer: c.ink,
    secondary: c.accent, onSecondary: c.dark ? c.bg : Colors.white, secondaryContainer: c.accentTint, onSecondaryContainer: c.ink,
    error: c.red, onError: c.dark ? c.bg : Colors.white, errorContainer: c.redTint, onErrorContainer: c.ink,
    surface: c.bg, onSurface: c.ink, onSurfaceVariant: c.muted, outline: c.steel, outlineVariant: c.line,
    surfaceContainerLowest: c.surface, surfaceContainerLow: c.surface, surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface, surfaceContainerHighest: c.sunken,
  );
  const even = TextLeadingDistribution.even;
  TextStyle display(double size, [double height = 1.0]) => c.web ? wide(size * c.figure, color: c.ink, height: height) : TextStyle(
      fontFamily: c.display, fontSize: size * c.figure, height: c.dark ? height * .92 : height * 1.08, fontWeight: FontWeight.w700, color: c.ink,
      letterSpacing: c.dark ? 0 : -.4, leadingDistribution: even);
  TextStyle body(double size, FontWeight w, [double height = 1.4]) => c.web
      ? TextStyle(fontFamily: 'Hanken', fontFamilyFallback: const ['HankenExt', 'Manrope'], fontSize: size, height: height, fontWeight: w, fontVariations: [FontVariation('wght', w.value.toDouble())], color: c.ink, leadingDistribution: even)
      : TextStyle(fontFamily: c.dark ? 'Hind' : 'Manrope', fontSize: size, height: height, fontWeight: w, color: c.ink, leadingDistribution: even);
  final strong = c.dark ? FontWeight.w600 : FontWeight.w700;
  final text = TextTheme(
    displayLarge: display(76), displayMedium: display(54), displaySmall: display(42),
    headlineLarge: display(35, 1.04), headlineMedium: display(29, 1.06), headlineSmall: display(24, 1.1),
    titleLarge: c.web ? wide(21, color: c.ink, height: 1.15) : c.dark ? display(23, 1.1).copyWith(fontWeight: FontWeight.w600) : body(19, FontWeight.w800, 1.25),
    titleMedium: body(16.5, strong, 1.3), titleSmall: body(15, strong, 1.3),
    bodyLarge: body(16.5, FontWeight.w500, 1.45), bodyMedium: body(15.5, FontWeight.w500), bodySmall: body(14, FontWeight.w500).copyWith(color: c.muted),
    labelLarge: body(16.5, strong, 1.2), labelMedium: body(14, strong, 1.2), labelSmall: body(13, strong, 1.2),
  );
  final OutlinedBorder pill = c.web ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)) : const StadiumBorder();
  WidgetStateProperty<OutlinedBorder>? slab(Color edge) => !c.web
      ? null
      : WidgetStateProperty.resolveWith((s) => SlabBorder(
          edge: edge,
          depth: s.contains(WidgetState.disabled) ? 0 : s.contains(WidgetState.pressed) ? 1 : s.contains(WidgetState.hovered) || s.contains(WidgetState.focused) ? 6 : 4));
  OutlineInputBorder field(Color color, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(Corner.field), borderSide: BorderSide(color: color, width: w));
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [c],
    fontFamily: c.web ? 'Hanken' : c.dark ? 'Hind' : 'Manrope',
    fontFamilyFallback: c.web ? const ['HankenExt', 'Manrope'] : null,
    textTheme: text,
    scaffoldBackgroundColor: c.bg,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg, foregroundColor: c.ink, elevation: 0, scrolledUnderElevation: 0,
      centerTitle: false, titleTextStyle: text.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: Size(64, c.web ? 50 : 54), shape: pill, textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)).copyWith(shape: slab(c.dark ? const Color(0x8C000000) : const Color(0x47000000))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 54), shape: pill, textStyle: text.labelLarge,
          foregroundColor: c.ink, backgroundColor: c.dark ? c.sunken : c.surface, side: BorderSide(color: c.dark ? c.sunken : c.line, width: c.web ? 2 : 1.5), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), shape: pill, textStyle: text.labelLarge, foregroundColor: c.accent),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: c.surface, contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: field(c.line), enabledBorder: field(c.dark ? c.line : c.steel.withValues(alpha: .55), 1.5), focusedBorder: field(c.accent, 2),
      errorBorder: field(c.red, 1.5), focusedErrorBorder: field(c.red, 2),
      labelStyle: text.bodyMedium?.copyWith(color: c.muted), hintStyle: text.bodyMedium?.copyWith(color: c.muted),
      helperStyle: text.bodySmall, helperMaxLines: 3, errorMaxLines: 3,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surface, selectedColor: c.dark ? c.fill : c.ink, side: BorderSide(color: c.dark ? c.surface : c.line),
      shape: pill, labelStyle: text.labelMedium, secondaryLabelStyle: text.labelMedium?.copyWith(color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        shape: WidgetStatePropertyAll(pill),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (c.dark ? c.fill : c.ink) : c.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : c.ink),
        side: WidgetStatePropertyAll(BorderSide(color: c.line)),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.page), iconColor: c.muted,
      titleTextStyle: text.titleMedium, subtitleTextStyle: text.bodySmall, minVerticalPadding: 12,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.nav, indicatorColor: c.dark ? c.fill : c.navMark,
      selectedIconTheme: IconThemeData(color: c.dark ? Colors.white : c.onPop), unselectedIconTheme: IconThemeData(color: c.navInk),
      selectedLabelTextStyle: text.labelMedium?.copyWith(color: c.navOn), unselectedLabelTextStyle: text.labelMedium?.copyWith(color: c.navInk),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.titleSmall, unselectedLabelStyle: text.titleSmall, labelColor: c.ink, unselectedLabelColor: c.muted,
      indicatorColor: c.accent, dividerColor: c.line, indicatorSize: TabBarIndicatorSize.label,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bg, showDragHandle: true, dragHandleColor: c.steel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: c.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(c.web ? 18 : 28)),
        titleTextStyle: text.titleLarge, contentTextStyle: text.bodyMedium),
    popupMenuTheme: PopupMenuThemeData(color: c.surface, textStyle: text.bodyMedium, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.field))),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.bg), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.field)), actionTextColor: c.yellow),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent, linearTrackColor: c.sunken),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: c.fill, foregroundColor: c.onFill, extendedTextStyle: text.labelLarge, shape: pill),
  );
}
