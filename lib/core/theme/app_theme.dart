import 'package:flutter/material.dart';

class AppTheme {
  static const night = Color(0xFF12091F);
  static const violet = Color(0xFFB026FF);
  static const cloud = Color(0xFFF5F2FA);
  static const mint = Color(0xFF00F0C8);
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF12091F) : cloud;
    final surface = dark ? const Color(0xFF1D1230) : const Color(0xFFFFFFFF);
    final foreground = dark ? const Color(0xFFF7F2FF) : night;
    final muted = dark ? const Color(0xFFB5A8C5) : const Color(0xFF70667E);
    final line = dark ? const Color(0xFF382749) : const Color(0xFFE2DAED);
    final accent = dark ? const Color(0xFFB026FF) : violet;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: violet,
          brightness: brightness,
        ).copyWith(
          surface: bg,
          onSurface: foreground,
          onSurfaceVariant: muted,
          primary: accent,
          onPrimary: Colors.white,
          primaryContainer: dark
              ? const Color(0xFF38144D)
              : const Color(0xFFF0DEFF),
          onPrimaryContainer: foreground,
          secondary: dark ? mint : const Color(0xFF007D6E),
          onSecondary: dark ? night : Colors.white,
          secondaryContainer: dark
              ? const Color(0xFF12342F)
              : const Color(0xFFD7FAF3),
          onSecondaryContainer: foreground,
          surfaceContainerLowest: surface,
          surfaceContainerLow: surface,
          surfaceContainer: surface,
          surfaceContainerHigh: surface,
          surfaceContainerHighest: dark
              ? const Color(0xFF291B3B)
              : const Color(0xFFECE5F4),
          outline: muted,
          outlineVariant: line,
        );
    TextStyle heading(double size, FontWeight weight) => TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      fontWeight: weight,
      height: 1.18,
      letterSpacing: -0.6,
      color: foreground,
    );
    final text =
        TextTheme(
              displayLarge: heading(64, FontWeight.w800),
              displayMedium: heading(50, FontWeight.w800),
              displaySmall: heading(40, FontWeight.w800),
              headlineLarge: heading(32, FontWeight.w800),
              headlineMedium: heading(26, FontWeight.w700),
              headlineSmall: heading(24, FontWeight.w700),
              titleLarge: heading(21, FontWeight.w700),
              titleMedium: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
              titleSmall: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
              bodyLarge: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                height: 1.55,
              ),
              bodyMedium: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                height: 1.55,
              ),
              bodySmall: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                height: 1.5,
                color: muted,
              ),
              labelLarge: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
              labelMedium: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
              labelSmall: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
              ),
            )
            .apply(
              fontFamily: 'Inter',
              bodyColor: foreground,
              displayColor: foreground,
            )
            .copyWith(
              displayLarge: heading(64, FontWeight.w800),
              displayMedium: heading(50, FontWeight.w800),
              displaySmall: heading(40, FontWeight.w800),
              headlineLarge: heading(32, FontWeight.w800),
              headlineMedium: heading(26, FontWeight.w700),
              headlineSmall: heading(24, FontWeight.w700),
              titleLarge: heading(21, FontWeight.w700),
            );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final button = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      textTheme: text,
      scaffoldBackgroundColor: bg,
      splashFactory: InkSparkle.splashFactory,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: shape.copyWith(side: BorderSide(color: line)),
        clipBehavior: Clip.antiAlias,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: foreground,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: text.bodyMedium?.copyWith(
          color: muted,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: text.labelLarge?.copyWith(color: accent),
        helperStyle: text.bodySmall,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixStyle: text.labelMedium?.copyWith(color: muted),
        hintStyle: TextStyle(color: muted, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 19,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          side: WidgetStatePropertyAll(BorderSide(color: line)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: text.labelLarge,
          minimumSize: const Size(48, 48),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        labelStyle: text.labelMedium,
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 28),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        iconColor: scheme.secondary,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodyMedium?.copyWith(color: muted),
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Icon(Icons.check_rounded, size: 16)
              : null,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        textColor: foreground,
        collapsedTextColor: foreground,
        iconColor: scheme.secondary,
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: line),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: line),
        ),
        backgroundColor: surface,
        collapsedBackgroundColor: surface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primary,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? foreground : muted,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface, shape: shape),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: night,
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: shape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.secondary,
        linearTrackColor: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
