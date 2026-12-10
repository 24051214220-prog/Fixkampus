import 'package:flutter/material.dart';

class AppColors {
  static bool _isDark = false;

  static bool get isDark => _isDark;
  static void setDark(bool dark) => _isDark = dark;

  // Brand blue stays high-contrast for buttons, headers, and logo fills in both modes.
  static const Color brandBlue = Color(0xFF0D47A1);
  static const Color accent = Color(0xFFF59E0B);

  static Color get primary => _isDark ? const Color(0xFF60A5FA) : const Color(0xFF0D47A1);
  static Color get primaryLight => _isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E63D5);
  static Color get primarySoftBg => _isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF);

  static Color get background => _isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
  static Color get surface => _isDark ? const Color(0xFF151E2E) : const Color(0xFFFFFFFF);
  static Color get border => _isDark ? const Color(0xFF273549) : const Color(0xFFCBD5E1);
  static Color get textPrimary => _isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
  static Color get textSecondary => _isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  static Color get success => _isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
  static Color get warning => _isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
  static Color get danger => _isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);

  // High-contrast badge palettes (light & dark)
  static Color get pendingBg => _isDark ? const Color(0xFF451A03) : const Color(0xFFFEF3C7);
  static Color get pendingFg => _isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

  static Color get verifiedBg => _isDark ? const Color(0xFF172554) : const Color(0xFFDBEAFE);
  static Color get verifiedFg => _isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF);

  static Color get inProgressBg => _isDark ? const Color(0xFF2E1065) : const Color(0xFFEDE9FE);
  static Color get inProgressFg => _isDark ? const Color(0xFFC4B5FD) : const Color(0xFF5B21B6);

  static Color get doneBg => _isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5);
  static Color get doneFg => _isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46);

  static Color get confirmedBg => _isDark ? const Color(0xFF052E16) : const Color(0xFFDCFCE7);
  static Color get confirmedFg => _isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);

  static Color get reopenedBg => _isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2);
  static Color get reopenedFg => _isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);

  static Color get lowBg => _isDark ? const Color(0xFF082F49) : const Color(0xFFE0F2FE);
  static Color get lowFg => _isDark ? const Color(0xFF7DD3FC) : const Color(0xFF075985);
}

class AppTypography {
  static TextStyle get h1 => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.25,
      );

  static TextStyle get h2 => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.3,
      );

  static TextStyle get h3 => TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 1.35,
      );

  static TextStyle get body => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        height: 1.45,
      );

  static TextStyle get caption => TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle get badge => const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        height: 1.2,
      );
}

class AppTheme {
  static const double cardRadius = 14;
  static const double controlRadius = 10;
  static const double screenPadding = 16;

  static BoxDecoration cardDecoration({Color? color, Color? borderColor}) {
    return BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      border: Border.all(color: borderColor ?? AppColors.border, width: 1),
    );
  }

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    final surface = isDark ? const Color(0xFF151E2E) : const Color(0xFFFFFFFF);
    final border = isDark ? const Color(0xFF273549) : const Color(0xFFCBD5E1);
    final textPrimary = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final primaryAccent = isDark ? const Color(0xFF60A5FA) : AppColors.brandBlue;
    final danger = isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);

    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandBlue,
      brightness: brightness,
      primary: primaryAccent,
      secondary: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E63D5),
      surface: surface,
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: bg,
      canvasColor: surface,
      cardColor: surface,
      dividerColor: border,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? primaryAccent : textSecondary);
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        contentTextStyle: TextStyle(fontSize: 14, color: textPrimary),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          side: BorderSide(color: border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: primaryAccent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: danger),
        ),
        labelStyle: TextStyle(fontSize: 14, color: textSecondary),
        hintStyle: TextStyle(fontSize: 14, color: textSecondary),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
