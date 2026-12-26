import 'package:material_ui/material_ui.dart';
import 'habit.dart';

enum AppThemeId {
  obsidianAurora,
  pureAmoled,
  roseGoldLuxe,
  midnightSapphire,
  pearlGlass,
}

enum AccentGlowId {
  emerald,
  roseGold,
  sapphire,
  violet,
  amber,
}

class AccentGlow {
  const AccentGlow({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
  });

  final AccentGlowId id;
  final String name;
  final Color primary;
  final Color secondary;

  static const List<AccentGlow> all = [
    AccentGlow(
      id: AccentGlowId.emerald,
      name: 'Emerald',
      primary: Color(0xFF22C55E),
      secondary: Color(0xFF06B6D4),
    ),
    AccentGlow(
      id: AccentGlowId.roseGold,
      name: 'Rose Gold',
      primary: Color(0xFFF2A7A0),
      secondary: Color(0xFFF5D0B5),
    ),
    AccentGlow(
      id: AccentGlowId.sapphire,
      name: 'Sapphire',
      primary: Color(0xFF3B82F6),
      secondary: Color(0xFF38BDF8),
    ),
    AccentGlow(
      id: AccentGlowId.violet,
      name: 'Violet',
      primary: Color(0xFFA855F7),
      secondary: Color(0xFFEC4899),
    ),
    AccentGlow(
      id: AccentGlowId.amber,
      name: 'Amber',
      primary: Color(0xFFF59E0B),
      secondary: Color(0xFFF97316),
    ),
  ];

  static AccentGlow byId(AccentGlowId id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);
}

class AppThemePreset {
  const AppThemePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.cardBorder,
    required this.specularTop,
    required this.textPrimary,
    required this.textSecondary,
    required this.auroraOne,
    required this.auroraTwo,
    required this.auroraThree,
    required this.defaultAccent,
  });

  final AppThemeId id;
  final String name;
  final String subtitle;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color cardBorder;
  final Color specularTop;
  final Color textPrimary;
  final Color textSecondary;
  final Color auroraOne;
  final Color auroraTwo;
  final Color auroraThree;
  final AccentGlowId defaultAccent;

  bool get isDark => brightness == Brightness.dark;

  // Consistent, accessible scorecard sign colors across all themes
  Color get positiveColor =>
      isDark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);
  Color get neutralColor =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
  Color get negativeColor =>
      isDark ? const Color(0xFFF43F5E) : const Color(0xFFE11D48);

  Color colorForSign(HabitSign sign) => switch (sign) {
        HabitSign.positive => positiveColor,
        HabitSign.neutral => neutralColor,
        HabitSign.negative => negativeColor,
      };

  static const List<AppThemePreset> all = [
    AppThemePreset(
      id: AppThemeId.obsidianAurora,
      name: 'Obsidian Aurora',
      subtitle: 'Deep glass with subtle emerald shimmer',
      brightness: Brightness.dark,
      background: Color(0xFF090D14),
      surface: Color(0xB8131A26),
      surfaceElevated: Color(0xD9192232),
      cardBorder: Color(0x1CFFFFFF),
      specularTop: Color(0x42FFFFFF),
      textPrimary: Color(0xFFF1F5F9),
      textSecondary: Color(0xFF94A3B8),
      auroraOne: Color(0xFF10B981),
      auroraTwo: Color(0xFF3B82F6),
      auroraThree: Color(0xFF7C3AED),
      defaultAccent: AccentGlowId.emerald,
    ),
    AppThemePreset(
      id: AppThemeId.pureAmoled,
      name: 'Pure AMOLED Black',
      subtitle: 'True pitch black with crisp glass edges',
      brightness: Brightness.dark,
      background: Color(0xFF000000),
      surface: Color(0xC70C0C0E),
      surfaceElevated: Color(0xE6141418),
      cardBorder: Color(0x26FFFFFF),
      specularTop: Color(0x52FFFFFF),
      textPrimary: Color(0xFFFFFFFF),
      textSecondary: Color(0xFF9CA3AF),
      auroraOne: Color(0xFFF2A7A0),
      auroraTwo: Color(0xFF22C55E),
      auroraThree: Color(0xFF3B82F6),
      defaultAccent: AccentGlowId.roseGold,
    ),
    AppThemePreset(
      id: AppThemeId.roseGoldLuxe,
      name: 'Rose Gold Luxe',
      subtitle: 'Velvet dark plum with champagne glow',
      brightness: Brightness.dark,
      background: Color(0xFF110A0D),
      surface: Color(0xC21D1216),
      surfaceElevated: Color(0xE026171D),
      cardBorder: Color(0x2EF2A7A0),
      specularTop: Color(0x66F5D0B5),
      textPrimary: Color(0xFFFBF1EE),
      textSecondary: Color(0xFFC9A8A3),
      auroraOne: Color(0xFFF2A7A0),
      auroraTwo: Color(0xFFF5D0B5),
      auroraThree: Color(0xFFB76E79),
      defaultAccent: AccentGlowId.roseGold,
    ),
    AppThemePreset(
      id: AppThemeId.midnightSapphire,
      name: 'Midnight Sapphire',
      subtitle: 'Deep navy glass with electric cyan aura',
      brightness: Brightness.dark,
      background: Color(0xFF050A16),
      surface: Color(0xBA0E1930),
      surfaceElevated: Color(0xDE132240),
      cardBorder: Color(0x2460A5FA),
      specularTop: Color(0x4E93C5FD),
      textPrimary: Color(0xFFEFF6FF),
      textSecondary: Color(0xFF93B0D8),
      auroraOne: Color(0xFF2563EB),
      auroraTwo: Color(0xFF06B6D4),
      auroraThree: Color(0xFF6366F1),
      defaultAccent: AccentGlowId.sapphire,
    ),
    AppThemePreset(
      id: AppThemeId.pearlGlass,
      name: 'Pearl Glass',
      subtitle: 'Luminous light frosted white glass',
      brightness: Brightness.light,
      background: Color(0xFFF4F6FA),
      surface: Color(0xD9FFFFFF),
      surfaceElevated: Color(0xF5FFFFFF),
      cardBorder: Color(0x160F172A),
      specularTop: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF64748B),
      auroraOne: Color(0xFF6EE7B7),
      auroraTwo: Color(0xFF93C5FD),
      auroraThree: Color(0xFFFBCFE8),
      defaultAccent: AccentGlowId.emerald,
    ),
  ];

  static AppThemePreset byId(AppThemeId id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);

  ThemeData buildThemeData(AccentGlow accent) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent.primary,
      brightness: brightness,
      surface: surface,
    ).copyWith(
      primary: accent.primary,
      secondary: accent.secondary,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      splashFactory: InkSparkle.splashFactory,
      dividerColor: cardBorder,
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
          color: textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: textSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
