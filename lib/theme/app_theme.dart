import 'package:material_ui/material_ui.dart';

class AppConstants {
  static const String appName = 'VetPocket';
  static const String appVersion = '0.7.0-beta';
  static const int buildNumber = 39;
  static const String githubRepo = 'oAukie/VetPocket';
}

class AppColors {
  // Warm & friendly soft teal / sage palette
  static const Color tealPrimary = Color(0xFF2A7B76);
  static const Color tealDeep = Color(0xFF1D5B57);
  static const Color sageAccent = Color(0xFF6BA898);
  static const Color sageSoft = Color(0xFFE3F1ED);
  static const Color warmCream = Color(0xFFF7F9F7);
  static const Color warmSurface = Color(0xFFFFFFFF);
  static const Color darkBg = Color(0xFF101918);
  static const Color darkSurface = Color(0xFF182423);
  static const Color darkSurfaceHigh = Color(0xFF20302E);

  // Semantic accents
  static const Color amberWarn = Color(0xFFD9822B);
  static const Color amberSoft = Color(0xFFFFF1E0);
  static const Color coralAlert = Color(0xFFC94A4A);
  static const Color coralSoft = Color(0xFFFDEAEA);
  static const Color mintSuccess = Color(0xFF2E8B63);
  static const Color mintSoft = Color(0xFFE2F5EC);
  static const Color skyInfo = Color(0xFF3A7CA5);
  static const Color skySoft = Color(0xFFE6F1F8);

  // Pet tag palette
  static const List<Color> petTagColors = [
    Color(0xFF2A7B76), // Teal
    Color(0xFF5A8F7B), // Sage
    Color(0xFFD9822B), // Amber
    Color(0xFF3A7CA5), // Sky
    Color(0xFF8C6BB1), // Lavender
    Color(0xFFC96A6A), // Rose
    Color(0xFF6B8E4E), // Olive
    Color(0xFF4D6B88), // Slate
  ];
}

class AppTheme {
  static ThemeData light({Color? seedOverride, bool compact = false}) {
    final hasOverride = seedOverride != null;
    final primaryColor = seedOverride ?? AppColors.tealPrimary;
    final colorScheme = hasOverride
        ? ColorScheme.fromSeed(
            seedColor: seedOverride,
            brightness: Brightness.light,
            surface: AppColors.warmSurface,
            error: AppColors.coralAlert,
          )
        : ColorScheme.fromSeed(
            seedColor: AppColors.tealPrimary,
            brightness: Brightness.light,
            primary: AppColors.tealPrimary,
            onPrimary: Colors.white,
            primaryContainer: AppColors.sageSoft,
            onPrimaryContainer: AppColors.tealDeep,
            secondary: AppColors.sageAccent,
            surface: AppColors.warmSurface,
            error: AppColors.coralAlert,
          );
    final accent = colorScheme.primary;
    final accentDeep = hasOverride ? colorScheme.onPrimaryContainer : AppColors.tealDeep;
    final accentSoft = hasOverride ? colorScheme.primaryContainer : AppColors.sageSoft;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      scaffoldBackgroundColor: AppColors.warmCream,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmCream,
        foregroundColor: Color(0xFF18302E),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Color(0xFF18302E),
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.warmSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          side: const BorderSide(color: Color(0xFFE4ECE9), width: 1),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: compact,
        contentPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 0)
            : null,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF2F6F4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDDE7E4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primaryColor, width: 1.6),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 10 : 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: colorScheme.onPrimary,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 20,
            vertical: compact ? 10 : 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentDeep,
          side: BorderSide(color: hasOverride ? accent.withValues(alpha: 0.45) : const Color(0xFFBBD2CC)),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 9 : 13,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.warmSurface,
        elevation: 0,
        height: compact ? 62 : 70,
        indicatorColor: accentSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accentDeep : const Color(0xFF607471),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : const Color(0xFF6B7F7C),
            size: 24,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: Color(0xFFDDE7E4)),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE7EFEC),
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData dark({Color? seedOverride, bool compact = false}) {
    final hasOverride = seedOverride != null;
    final colorScheme = hasOverride
        ? ColorScheme.fromSeed(
            seedColor: seedOverride,
            brightness: Brightness.dark,
            surface: AppColors.darkSurface,
            error: const Color(0xFFEF7E7E),
          )
        : ColorScheme.fromSeed(
            seedColor: AppColors.sageAccent,
            brightness: Brightness.dark,
            primary: const Color(0xFF72C2B2),
            onPrimary: const Color(0xFF0B2421),
            primaryContainer: const Color(0xFF1F3D39),
            onPrimaryContainer: const Color(0xFFB7EAE0),
            secondary: const Color(0xFF8AC4B4),
            surface: AppColors.darkSurface,
            error: const Color(0xFFEF7E7E),
          );
    final accent = colorScheme.primary;
    final accentContainer = colorScheme.primaryContainer;
    final accentOnContainer = colorScheme.onPrimaryContainer;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      scaffoldBackgroundColor: AppColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: Color(0xFFE8F2EF),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Color(0xFFE8F2EF),
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
          side: const BorderSide(color: Color(0xFF283B39), width: 1),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: compact,
        contentPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 0)
            : null,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2E4542)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 10 : 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: colorScheme.onPrimary,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 20,
            vertical: compact ? 10 : 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentOnContainer,
          side: BorderSide(color: hasOverride ? accent.withValues(alpha: 0.45) : const Color(0xFF334E4B)),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 9 : 13,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        elevation: 0,
        height: compact ? 62 : 70,
        indicatorColor: accentContainer,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accentOnContainer : const Color(0xFF8AA19D),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : const Color(0xFF8AA19D),
            size: 24,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: Color(0xFF2E4542)),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF253735),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
