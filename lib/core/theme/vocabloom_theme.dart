import 'package:material_ui/material_ui.dart';

/// Bright, luminous Vocabloom palette anchored directly in the app icon:
/// Vibrant Blue + Sky Azure, Fresh Emerald + Mint Green, Crisp White,
/// with restrained sunlight-yellow warmth for streak & mastery moments.
class VocabloomColors {
  // 1. BIRU CERAH (Brand & Focus)
  static const Color deepNavy = Color(0xFF1E3A8A);
  static const Color royalBlue = Color(0xFF1D4ED8);
  static const Color primaryBlue = Color(0xFF2563EB);
  static const Color primaryBlueShadow = Color(0xFF1D4ED8);
  static const Color skyBlue = Color(0xFF0EA5E9);
  static const Color skyBright = Color(0xFF38BDF8);
  static const Color blueTint = Color(0xFFEFF6FF);
  static const Color blueTintDark = Color(0xFF152749);

  // 2. HIJAU SEGAR (Growth, Memory & Bloom)
  static const Color bloomGreen = Color(0xFF16A34A);
  static const Color bloomGreenShadow = Color(0xFF15803D);
  static const Color sproutGreen = Color(0xFF22C55E);
  static const Color mintGreen = Color(0xFF4ADE80);
  static const Color greenTint = Color(0xFFECFDF5);
  static const Color greenTintDark = Color(0xFF102E20);

  // 3. PUTIH CERAH & Neutral Ink
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color lightCanvas = Color(0xFFF5F9FF);
  static const Color darkCanvas = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131D31);
  static const Color darkSurfaceAlt = Color(0xFF1A2742);
  static const Color inkNavy = Color(0xFF0F172A);
  // Slate 600 passes WCAG AA (>= 6.4:1) on light canvas and white surfaces.
  static const Color slateMuted = Color(0xFF475569);
  static const Color slateMutedDark = Color(0xFFA8B8CE);
  static const Color hairlineLight = Color(0xFFE5EDF8);
  static const Color hairlineDark = Color(0xFF23324F);
  static const Color onGradientMuted = Color(0xEBFFFFFF);

  // 4. Restrained Semantic Accents (Streak / Sunlight Ray / SRS Thumb Clarity)
  static const Color sunlightYellow = Color(0xFFFACC15);
  static const Color warmAmber = Color(0xFFF59E0B);
  static const Color warmAmberShadow = Color(0xFFD97706);
  static const Color coralRose = Color(0xFFF43F5E);
  static const Color coralRoseShadow = Color(0xFFE11D48);

  static Color stageColor(String stage) {
    switch (stage) {
      case 'bloom':
        return sproutGreen;
      case 'bud':
        return skyBlue;
      case 'sprout':
        return primaryBlue;
      case 'wilted':
        return warmAmber;
      default:
        return slateMuted;
    }
  }

  static String stageShortLabel(String stage) {
    switch (stage) {
      case 'bloom':
        return 'Mekar';
      case 'bud':
        return 'Kuncup';
      case 'sprout':
        return 'Tunas';
      case 'wilted':
        return 'Perlu ulang';
      default:
        return 'Benih';
    }
  }
}

class VocabloomPalette {
  const VocabloomPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceSoft,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.shadow,
    required this.blueTint,
    required this.greenTint,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceSoft;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color shadow;
  final Color blueTint;
  final Color greenTint;

  static VocabloomPalette of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return const VocabloomPalette(
        isDark: true,
        canvas: VocabloomColors.darkCanvas,
        surface: VocabloomColors.darkSurface,
        surfaceSoft: VocabloomColors.darkSurfaceAlt,
        border: VocabloomColors.hairlineDark,
        textPrimary: Color(0xFFF8FAFC),
        textSecondary: VocabloomColors.slateMutedDark,
        shadow: Color(0x44000000),
        blueTint: VocabloomColors.blueTintDark,
        greenTint: VocabloomColors.greenTintDark,
      );
    }
    return const VocabloomPalette(
      isDark: false,
      canvas: VocabloomColors.lightCanvas,
      surface: VocabloomColors.pureWhite,
      surfaceSoft: Color(0xFFEEF4FC),
      border: VocabloomColors.hairlineLight,
      textPrimary: VocabloomColors.inkNavy,
      textSecondary: VocabloomColors.slateMuted,
      shadow: Color(0x142563EB),
      blueTint: VocabloomColors.blueTint,
      greenTint: VocabloomColors.greenTint,
    );
  }
}

class VocabloomTheme {
  static const String uiFont = 'PlusJakartaSans';
  static const String displayFont = 'Fredoka';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final canvas = isDark
        ? VocabloomColors.darkCanvas
        : VocabloomColors.lightCanvas;
    final surface = isDark
        ? VocabloomColors.darkSurface
        : VocabloomColors.pureWhite;
    final ink = isDark ? const Color(0xFFF8FAFC) : VocabloomColors.inkNavy;
    final muted = isDark
        ? VocabloomColors.slateMutedDark
        : VocabloomColors.slateMuted;
    final border = isDark
        ? VocabloomColors.hairlineDark
        : VocabloomColors.hairlineLight;

    final scheme = ColorScheme.fromSeed(
      seedColor: VocabloomColors.primaryBlue,
      primary: VocabloomColors.primaryBlue,
      secondary: VocabloomColors.sproutGreen,
      surface: surface,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: uiFont,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w500),
        labelStyle: TextStyle(color: muted, fontWeight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: VocabloomColors.primaryBlue,
            width: 1.8,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
