import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Brand colors: white + blue in light mode, near-black + blue in dark mode.
class AppColors {
  static const blue = Color(0xFF2563EB);
  static const blueBright = Color(0xFF5B8CFF); // primary on dark backgrounds
  static const blueDeep = Color(0xFF1E3A8A);
  static const ink = Color(0xFF0B1220);
  static const night = Color(0xFF07080C);

  /// Gradient used on hero cards (verse of the day).
  static List<Color> heroGradient(Brightness b) => b == Brightness.dark
      ? const [Color(0xFF2F5BFF), Color(0xFF14224F)]
      : const [Color(0xFF2563EB), Color(0xFF1E3A8A)];
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue, brightness: b)
        .copyWith(
      primary: isDark ? AppColors.blueBright : AppColors.blue,
      onPrimary: Colors.white,
      primaryContainer:
          isDark ? const Color(0xFF15224A) : const Color(0xFFE6EEFF),
      onPrimaryContainer:
          isDark ? const Color(0xFFD9E4FF) : const Color(0xFF0B2A7A),
      secondaryContainer:
          isDark ? const Color(0xFF172140) : const Color(0xFFEDF2FF),
      onSecondaryContainer:
          isDark ? const Color(0xFFD9E4FF) : const Color(0xFF0B2A7A),
      surface: isDark ? AppColors.night : Colors.white,
      onSurface: isDark ? const Color(0xFFF2F4F8) : AppColors.ink,
      onSurfaceVariant:
          isDark ? const Color(0xFFA9B1C2) : const Color(0xFF5A6478),
      surfaceContainerLowest: isDark ? Colors.black : Colors.white,
      surfaceContainerLow:
          isDark ? const Color(0xFF0E1016) : const Color(0xFFF8FAFD),
      surfaceContainer:
          isDark ? const Color(0xFF13161E) : const Color(0xFFF3F6FB),
      surfaceContainerHigh:
          isDark ? const Color(0xFF1A1E28) : const Color(0xFFECF1F8),
      surfaceContainerHighest:
          isDark ? const Color(0xFF222735) : const Color(0xFFE4EAF3),
      outline: isDark ? const Color(0xFF6B7385) : const Color(0xFF8A93A6),
      outlineVariant:
          isDark ? const Color(0xFF262B38) : const Color(0xFFE2E7F0),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: NoSplash.splashFactory,
    );

    final t = base.textTheme;
    final text = t.copyWith(
      headlineLarge: t.headlineLarge
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: t.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: t.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );

    const pill = StadiumBorder();
    final rounded16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 56),
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56),
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary, width: 1.5),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pill,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: pill,
        elevation: 2,
        extendedTextStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: noBorder,
        enabledBorder: noBorder,
        disabledBorder: noBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: pill,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: states.contains(WidgetState.selected)
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            )),
      ),
      chipTheme: ChipThemeData(
        shape: pill,
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.primaryContainer,
        labelStyle: TextStyle(
            fontWeight: FontWeight.w600, color: scheme.onSurface),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: pill,
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: rounded16,
        titleTextStyle: text.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface),
        subtitleTextStyle:
            text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded16,
        backgroundColor: isDark ? const Color(0xFF222735) : AppColors.ink,
        contentTextStyle:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        actionTextColor: AppColors.blueBright,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: rounded16,
      ),
      dividerTheme:
          DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      progressIndicatorTheme:
          ProgressIndicatorThemeData(color: scheme.primary),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }
}
