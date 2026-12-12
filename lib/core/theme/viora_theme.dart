import 'dart:ui';
import 'package:flutter/material.dart';

/// Core brand color tokens for Viora AI (Royal Amethyst & Lavender Palette).
class VioraColors {
  VioraColors._();

  // Primary Purple Spectrum
  static const Color electricViolet = Color(0xFF8B5CF6);
  static const Color royalPurple = Color(0xFF7C3AED);
  static const Color deepAmethyst = Color(0xFF5B21B6);
  static const Color softOrchid = Color(0xFFC084FC);
  static const Color lavenderMist = Color(0xFFE9D5FF);
  static const Color neonMagenta = Color(0xFFE879F9);
  static const Color roseViolet = Color(0xFFEC4899);
  static const Color cosmicIndigo = Color(0xFF6366F1);

  // Dark Mode Surfaces (Midnight Amethyst)
  static const Color darkBg = Color(0xFF0A0514);
  static const Color darkSurface = Color(0xFF130A24);
  static const Color darkElevated = Color(0xFF1D1036);
  static const Color darkCard = Color(0xFF170D2C);
  static const Color darkBorder = Color(0xFF332059);
  static const Color darkTextPrimary = Color(0xFFF8F5FF);
  static const Color darkTextSecondary = Color(0xFFB5A4D6);

  // Light Mode Surfaces (Lavender Silk)
  static const Color lightBg = Color(0xFFFAF6FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF3EBFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE4D4FA);
  static const Color lightTextPrimary = Color(0xFF1A0D30);
  static const Color lightTextSecondary = Color(0xFF6A578C);

  // Semantic Accents
  static const Color closeFriendsGreen = Color(0xFF22C55E);
  static const Color liveCrimson = Color(0xFFF43F5E);
  static const Color aiCyanSpark = Color(0xFF38BDF8);
  static const Color goldSpark = Color(0xFFFBBF24);
}

class VioraGradients {
  VioraGradients._();

  static const LinearGradient primaryPurple = LinearGradient(
    colors: [Color(0xFF6D28D9), Color(0xFF8B5CF6), Color(0xFFC084FC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient storyRing = LinearGradient(
    colors: [
      Color(0xFF7C3AED),
      Color(0xFFA855F7),
      Color(0xFFEC4899),
      Color(0xFF6366F1),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient closeFriendsRing = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF8B5CF6), Color(0xFF34D399)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient aiAura = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF9333EA), Color(0xFFE879F9)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient darkCoverOverlay = LinearGradient(
    colors: [
      Color(0x220A0514),
      Color(0xAA130A24),
      Color(0xFF0A0514),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

@immutable
class VioraPalette extends ThemeExtension<VioraPalette> {
  const VioraPalette({
    required this.bg,
    required this.surface,
    required this.elevated,
    required this.card,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.glassTint,
    required this.glowColor,
    required this.isDark,
  });

  final Color bg;
  final Color surface;
  final Color elevated;
  final Color card;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color glassTint;
  final Color glowColor;
  final bool isDark;

  static const dark = VioraPalette(
    bg: VioraColors.darkBg,
    surface: VioraColors.darkSurface,
    elevated: VioraColors.darkElevated,
    card: VioraColors.darkCard,
    border: VioraColors.darkBorder,
    textPrimary: VioraColors.darkTextPrimary,
    textSecondary: VioraColors.darkTextSecondary,
    glassTint: Color(0xAA1B0F33),
    glowColor: Color(0x558B5CF6),
    isDark: true,
  );

  static const light = VioraPalette(
    bg: VioraColors.lightBg,
    surface: VioraColors.lightSurface,
    elevated: VioraColors.lightElevated,
    card: VioraColors.lightCard,
    border: VioraColors.lightBorder,
    textPrimary: VioraColors.lightTextPrimary,
    textSecondary: VioraColors.lightTextSecondary,
    glassTint: Color(0xCCFFFFFF),
    glowColor: Color(0x337C3AED),
    isDark: false,
  );

  @override
  VioraPalette copyWith({
    Color? bg,
    Color? surface,
    Color? elevated,
    Color? card,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? glassTint,
    Color? glowColor,
    bool? isDark,
  }) {
    return VioraPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      card: card ?? this.card,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      glassTint: glassTint ?? this.glassTint,
      glowColor: glowColor ?? this.glowColor,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  VioraPalette lerp(ThemeExtension<VioraPalette>? other, double t) {
    if (other is! VioraPalette) return this;
    return VioraPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glowColor: Color.lerp(glowColor, other.glowColor, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension VioraThemeContext on BuildContext {
  VioraPalette get viora =>
      Theme.of(this).extension<VioraPalette>() ?? VioraPalette.dark;
}

class VioraTheme {
  VioraTheme._();

  static ThemeData buildDarkTheme() => _buildTheme(VioraPalette.dark);

  static ThemeData buildLightTheme() => _buildTheme(VioraPalette.light);

  static ThemeData _buildTheme(VioraPalette palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: VioraColors.electricViolet,
      onPrimary: Colors.white,
      secondary: VioraColors.softOrchid,
      onSecondary: palette.isDark ? VioraColors.darkBg : Colors.white,
      tertiary: VioraColors.neonMagenta,
      onTertiary: Colors.white,
      error: VioraColors.liveCrimson,
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      outline: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bg,
      canvasColor: palette.surface,
      dividerColor: palette.border,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.border.withValues(alpha: 0.6)),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: palette.textPrimary,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: palette.textSecondary,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.elevated,
        contentTextStyle: TextStyle(color: palette.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: VioraColors.electricViolet.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

/// Reusable frosted-glass purple container with subtle glowing rim.
class VioraGlassBox extends StatelessWidget {
  const VioraGlassBox({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding,
    this.margin,
    this.blur = 18,
    this.borderColor,
    this.tintColor,
    this.showGlow = false,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blur;
  final Color? borderColor;
  final Color? tintColor;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: palette.glowColor,
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: tintColor ?? palette.glassTint,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor ??
                    VioraColors.softOrchid.withValues(alpha: 0.22),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

