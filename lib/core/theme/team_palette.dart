import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Couleurs d'une équipe : dégradé d'en-tête, fond clair, texte foncé, couleur principale.
class TeamPalette {
  final List<Color> gradient;
  final Color light;
  final Color dark;
  final Color main;

  const TeamPalette({
    required this.gradient,
    required this.light,
    required this.dark,
    required this.main,
  });

  static const na7la = TeamPalette(
    gradient: [AppColors.na7laPrimary, AppColors.na7laGlossTop, AppColors.na7laGlossBottom],
    light: AppColors.na7laLightBg,
    dark: AppColors.na7laDarkText,
    main: AppColors.na7laPrimary,
  );

  static const blue = TeamPalette(
    gradient: [AppColors.bluePrimary, AppColors.blueGlossTop, AppColors.blueGlossBottom],
    light: AppColors.blueLightBg,
    dark: AppColors.blueDarkText,
    main: AppColors.bluePrimary,
  );

  /// Joueur équilibré / sans match : couleurs de l'app
  static const neutral = TeamPalette(
    gradient: [AppColors.navyLight, AppColors.navy, AppColors.navyDark],
    light: Color(0xFFE2E8F0),
    dark: AppColors.navy,
    main: AppColors.navyLight,
  );
}
