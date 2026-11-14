import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Logo de l'application, toujours affiché dans un cercle.
/// Utilise `assets/images/logo.jpeg` s'il existe (recadré en cercle),
/// sinon un logo dessiné (disque jaune/bleu coupé en diagonale + ballon).
class AppLogo extends StatelessWidget {
  final double size;
  final bool glow;

  const AppLogo({super.key, this.size = 160, this.glow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      // Halo lumineux autour du cercle
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: glow
            ? [
          BoxShadow(
            color: AppColors.accentGold.withValues(alpha: 0.35),
            blurRadius: size * 0.3,
            spreadRadius: size * 0.02,
          ),
        ]
            : null,
      ),
      // Liseré blanc dessiné PAR-DESSUS l'image
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.lightBlue, width: size * 0.005),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo.jpeg',
          width: size,
          height: size,
          // cover : l'image remplit tout le cercle (les bords dépassants sont rognés)
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stack) => _fallbackLogo(),
        ),
      ),
    );
  }

  Widget _fallbackLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: CustomPaint(painter: _SplitCirclePainter())),
        Container(
          width: size * 0.5,
          height: size * 0.5,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(Icons.sports_soccer, size: size * 0.4, color: AppColors.navyDark),
        ),
      ],
    );
  }
}

class _SplitCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final yellow = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.accentGold, AppColors.na7laGlossTop],
      ).createShader(rect);
    final blue = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.bluePrimary, AppColors.blueGlossBottom],
      ).createShader(rect);

    // Diagonale haut-droite -> bas-gauche
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(s.width, 0)
        ..lineTo(0, s.height)
        ..close(),
      yellow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s.width, 0)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Nom de l'application : NA7LA (jaune) vs BLUE (bleu).
class AppWordmark extends StatelessWidget {
  final double fontSize;
  const AppWordmark({super.key, this.fontSize = 30});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'NA7LA', style: TextStyle(color: AppColors.accentGold)),
            TextSpan(
              text: '  VS  ',
              style: TextStyle(
                color: Colors.white70,
                fontSize: fontSize * 0.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const TextSpan(text: 'BLUE', style: TextStyle(color: Color(0xFF60A5FA))),
          ],
        ),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.5,
          shadows: const [Shadow(color: Colors.black54, blurRadius: 8)],
        ),
      ),
    );
  }
}