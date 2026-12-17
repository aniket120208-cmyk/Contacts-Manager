import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_palette.dart';

extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get texts => Theme.of(this).textTheme;
}

abstract final class AppTheme {
  static ThemeData light() {
    final palette = AppPalette.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.indigo,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.indigo,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE7E5FF),
      onPrimaryContainer: const Color(0xFF1E1B7A),
      secondary: AppColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFD3F4EF),
      onSecondaryContainer: const Color(0xFF074B43),
      tertiary: AppColors.amber,
      onTertiary: const Color(0xFF3D2600),
      tertiaryContainer: const Color(0xFFFEF0CE),
      onTertiaryContainer: const Color(0xFF5C3D00),
      error: AppColors.rose,
      onError: Colors.white,
      errorContainer: const Color(0xFFFFE4E8),
      onErrorContainer: const Color(0xFF7A1020),
      surface: palette.surface,
      onSurface: palette.ink,
      onSurfaceVariant: palette.muted,
      outline: const Color(0xFFC9D0E3),
      outlineVariant: palette.border,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF9FAFE),
      surfaceContainer: const Color(0xFFF1F3FA),
      surfaceContainerHigh: const Color(0xFFEAEDF7),
      surfaceContainerHighest: const Color(0xFFE3E7F4),
      shadow: const Color(0xFF0B1020),
      scrim: const Color(0xFF0B1020),
    );
    return _build(
      scheme: scheme,
      palette: palette,
      brightness: Brightness.light,
    );
  }

  static ThemeData dark() {
    final palette = AppPalette.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.indigo,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF8E8DFB),
      onPrimary: const Color(0xFF100D3D),
      primaryContainer: const Color(0xFF262378),
      onPrimaryContainer: const Color(0xFFE3E1FF),
      secondary: const Color(0xFF2DD4BF),
      onSecondary: const Color(0xFF052E2A),
      secondaryContainer: const Color(0xFF0F3F3A),
      onSecondaryContainer: const Color(0xFFB5F5EC),
      tertiary: const Color(0xFFFBBF24),
      onTertiary: const Color(0xFF3D2600),
      tertiaryContainer: const Color(0xFF44330F),
      onTertiaryContainer: const Color(0xFFFFE3A6),
      error: const Color(0xFFFB7185),
      onError: const Color(0xFF3B0710),
      errorContainer: const Color(0xFF4A1622),
      onErrorContainer: const Color(0xFFFFD9DF),
      surface: palette.surface,
      onSurface: palette.ink,
      onSurfaceVariant: palette.muted,
      outline: const Color(0xFF3C4767),
      outlineVariant: palette.border,
      surfaceContainerLowest: const Color(0xFF070A14),
      surfaceContainerLow: const Color(0xFF0D1222),
      surfaceContainer: const Color(0xFF11172B),
      surfaceContainerHigh: const Color(0xFF18213A),
      surfaceContainerHighest: const Color(0xFF1F2A47),
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _build(
      scheme: scheme,
      palette: palette,
      brightness: Brightness.dark,
    );
  }

  static ThemeData _build({
    required ColorScheme scheme,
    required AppPalette palette,
    required Brightness brightness,
  }) {
    final textTheme = _textTheme(palette);
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      fontFamily: 'PlusJakartaSans',
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: palette.ink),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: palette.ink),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceMuted.withValues(alpha: isDark ? 0.65 : 0.75),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: palette.muted.withValues(alpha: 0.85),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: palette.brand,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: palette.muted,
        suffixIconColor: palette.muted,
        errorStyle: textTheme.bodySmall?.copyWith(
          color: palette.danger,
          fontWeight: FontWeight.w600,
        ),
        errorMaxLines: 2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.brand, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.danger, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.danger, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: palette.brand,
          foregroundColor: isDark ? const Color(0xFF100D3D) : Colors.white,
          disabledBackgroundColor: palette.brand.withValues(alpha: 0.45),
          disabledForegroundColor: isDark
              ? const Color(0xFF100D3D).withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.8),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: palette.ink,
          side: BorderSide(color: palette.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.brand,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.brand,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        extendedTextStyle: textTheme.labelLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.brandSoft,
        side: BorderSide(color: palette.border),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: textTheme.labelMedium?.copyWith(color: palette.ink),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: palette.brand,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.ink,
        elevation: 10,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.background,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: isDark ? const Color(0xFF9B9AFF) : const Color(0xFFC7D2FE),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.brand,
        linearTrackColor: palette.brandSoft,
        circularTrackColor: palette.brandSoft,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: palette.background),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.brand,
        selectionColor: palette.brand.withValues(alpha: 0.22),
        selectionHandleColor: palette.brand,
      ),
    );
  }

  static TextTheme _textTheme(AppPalette palette) {
    final body = TextTheme(
      bodyLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w500,
        fontSize: 16,
        height: 1.5,
        color: palette.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w500,
        fontSize: 14,
        height: 1.45,
        color: palette.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w500,
        fontSize: 12.5,
        height: 1.4,
        color: palette.muted,
      ),
      labelLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        fontSize: 15,
        letterSpacing: 0.1,
        color: palette.ink,
      ),
      labelMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
        letterSpacing: 0.1,
        color: palette.ink,
      ),
      labelSmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        fontSize: 11,
        letterSpacing: 0.3,
        color: palette.muted,
      ),
    );
    return body.copyWith(
      displayLarge: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w800,
        fontSize: 42,
        height: 1.08,
        letterSpacing: -1.3,
        color: palette.ink,
      ),
      displayMedium: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w800,
        fontSize: 35,
        height: 1.12,
        letterSpacing: -1,
        color: palette.ink,
      ),
      displaySmall: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w800,
        fontSize: 30,
        height: 1.15,
        letterSpacing: -0.8,
        color: palette.ink,
      ),
      headlineLarge: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w800,
        fontSize: 28,
        height: 1.18,
        letterSpacing: -0.7,
        color: palette.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w700,
        fontSize: 24,
        height: 1.2,
        letterSpacing: -0.5,
        color: palette.ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w700,
        fontSize: 21,
        height: 1.25,
        letterSpacing: -0.4,
        color: palette.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Sora',
        fontWeight: FontWeight.w700,
        fontSize: 19,
        height: 1.25,
        letterSpacing: -0.3,
        color: palette.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        fontSize: 16,
        height: 1.3,
        letterSpacing: -0.1,
        color: palette.ink,
      ),
      titleSmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontWeight: FontWeight.w700,
        fontSize: 14,
        height: 1.3,
        color: palette.ink,
      ),
    );
  }
}
