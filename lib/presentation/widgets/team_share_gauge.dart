import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Jauge à deux couleurs : part des matchs joués avec la Na7la Team (jaune)
/// et avec la Blue Team (bleu), en pourcentage.
class TeamShareGauge extends StatelessWidget {
  final int na7laScore; // nombre de matchs avec Na7la
  final int blueScore; // nombre de matchs avec Blue
  final double height;

  const TeamShareGauge({
    super.key,
    required this.na7laScore,
    required this.blueScore,
    this.height = 16,
  });

  @override
  Widget build(BuildContext context) {
    final total = na7laScore + blueScore;
    final radius = BorderRadius.circular(height / 2);

    if (total == 0) {
      return Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: radius),
        child: Text(
          'Aucun match',
          style: TextStyle(
              fontSize: height * 0.62, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
        ),
      );
    }

    final na7la = (na7laScore * 100 / total).round();
    final blue = 100 - na7la;

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            if (na7la > 0)
              Expanded(
                flex: na7la,
                child: _segment('$na7la%', na7la,
                    const [AppColors.na7laPrimary, AppColors.na7laGlossTop], const Color(0xFF422006)),
              ),
            if (blue > 0)
              Expanded(
                flex: blue,
                child: _segment('$blue%', blue,
                    const [AppColors.bluePrimary, AppColors.blueGlossTop], Colors.white),
              ),
          ],
        ),
      ),
    );
  }

  Widget _segment(String label, int percent, List<Color> colors, Color textColor) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Center(
        // Le pourcentage n'est écrit que si le segment est assez large
        child: percent >= 14
            ? Text(
                label,
                style: TextStyle(
                  fontSize: height * 0.66,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
