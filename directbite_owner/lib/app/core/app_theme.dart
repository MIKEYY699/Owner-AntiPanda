import 'package:flutter/material.dart';

/// Brand colours (same orange as the DirectBite customer app).
class AppColors {
  static const primary = Color(0xFFC8421B);
  static const primarySoft = Color(0x1AC8421B);
  static const background = Color(0xFFFAF7F2);
  static const surface = Colors.white;
  static const text = Color(0xFF1F1A17);
  static const muted = Color(0xFF7A6F68);
  static const border = Color(0xFFE8E1D9);
  static const success = Color(0xFF2E7D5B);
  static const successSoft = Color(0x1A2E7D5B);
  static const warning = Color(0xFFC77D00);
  static const warningSoft = Color(0x1FC77D00);
  static const danger = Color(0xFFC62828);
  static const dangerSoft = Color(0x1AC62828);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(primary: AppColors.primary);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}
