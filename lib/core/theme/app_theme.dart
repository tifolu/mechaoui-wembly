import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';

/// Thème global « sportif » : bleu nuit, filet or, cartes arrondies + polices arabes.
class AppTheme {
  // ---------------------------------------------------------------------------
  // Polices arabes : déclarées dans pubspec.yaml (dossier assets/fonts/).
  // ---------------------------------------------------------------------------
  static const String headingFont = 'Bein'; //  Bein: titres, en-têtes, boutons
  static const String bodyFont = 'Bein'; //AmiraType : texte courant
  static const String accentFont = 'Bein'; // InstaArabi: décoratif (logo, grands titres)

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.navyLight).copyWith(
      primary: AppColors.navy,
      onPrimary: Colors.white,
      secondary: AppColors.accentGold,
      onSecondary: AppColors.navyDark,
      surface: Colors.white,
    );

    final base = ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont, // police par défaut de TOUT le texte
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.scaffoldBg,

      // En-têtes : bleu nuit + filet or en bas
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primaryHeader,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
        shape: Border(bottom: BorderSide(color: AppColors.accentGold, width: 3)),
      ),

      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: AppColors.navy.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          fontFamily: headingFont,
          color: AppColors.navy,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accentGold,
          foregroundColor: AppColors.navyDark,
          textStyle: const TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w900),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.navy, width: 1.5),
          textStyle: const TextStyle(fontFamily: headingFont, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(fontFamily: bodyFont, color: Colors.grey),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accentGold, width: 2),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryHeader,
        foregroundColor: Colors.white,
        elevation: 4,
        extendedTextStyle:
        const TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: const TextStyle(fontFamily: bodyFont, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    TextStyle? heading(TextStyle? style) => style?.copyWith(fontFamily: headingFont);
    final t = base.textTheme;

    return base.copyWith(
      textTheme: t.copyWith(
        displayLarge: heading(t.displayLarge),
        displayMedium: heading(t.displayMedium),
        displaySmall: heading(t.displaySmall),
        headlineLarge: heading(t.headlineLarge),
        headlineMedium: heading(t.headlineMedium),
        headlineSmall: heading(t.headlineSmall),
        titleLarge: heading(t.titleLarge),
        titleMedium: heading(t.titleMedium),
        titleSmall: heading(t.titleSmall),
        labelLarge: heading(t.labelLarge),
      ),
    );
  }
}
