import 'package:flutter/material.dart';

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.muted,
    required this.brand,
    required this.brandSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color muted;
  final Color brand;
  final Color brandSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color shadow;
  final bool isDark;

  static const AppPalette light = AppPalette(
    background: Color(0xFFF4F5FB),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF1F9),
    border: Color(0xFFE3E7F2),
    ink: Color(0xFF111528),
    muted: Color(0xFF667085),
    brand: Color(0xFF5B5BD6),
    brandSoft: Color(0xFFECEBFF),
    success: Color(0xFF0E9F6E),
    successSoft: Color(0xFFDDF6EC),
    warning: Color(0xFFD97706),
    warningSoft: Color(0xFFFEF1D6),
    danger: Color(0xFFE11D48),
    dangerSoft: Color(0xFFFFE4E9),
    shadow: Color(0x140B1020),
    isDark: false,
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF080B16),
    surface: Color(0xFF11172B),
    surfaceElevated: Color(0xFF151D35),
    surfaceMuted: Color(0xFF1A2340),
    border: Color(0xFF232D4B),
    ink: Color(0xFFF4F6FD),
    muted: Color(0xFF98A2B8),
    brand: Color(0xFF9B9AFF),
    brandSoft: Color(0xFF252363),
    success: Color(0xFF34D399),
    successSoft: Color(0xFF0F3D32),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF44330F),
    danger: Color(0xFFFB7185),
    dangerSoft: Color(0xFF4A1622),
    shadow: Color(0x66000000),
    isDark: true,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? muted,
    Color? brand,
    Color? brandSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? shadow,
    bool? isDark,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      brand: brand ?? this.brand,
      brandSoft: brandSoft ?? this.brandSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      shadow: shadow ?? this.shadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }

  static List<List<Color>> get avatarPalettes => const [
    [Color(0xFF6D5DF6), Color(0xFF4F46E5)],
    [Color(0xFF14B8A6), Color(0xFF0284C7)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFF10B981), Color(0xFF0D9488)],
    [Color(0xFFF43F5E), Color(0xFFBE123C)],
  ];

  static List<Color> avatarGradientFor(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return avatarPalettes[hash % avatarPalettes.length];
  }
}
