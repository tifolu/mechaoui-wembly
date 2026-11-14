import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Fond dégradé nuit -> gazon avec tracés de terrain en filigrane.
class SportBackground extends StatelessWidget {
  const SportBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyDark, AppColors.navy, Color(0xFF0B3B2E)],
        ),
      ),
      child: CustomPaint(painter: _PitchLinesPainter(), size: Size.infinite),
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  const _PitchLinesPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final frame = Rect.fromLTWH(16, 8, s.width - 32, s.height - 16);
    canvas.drawRect(frame, line);

    final midY = s.height * 0.42;
    canvas.drawLine(Offset(frame.left, midY), Offset(frame.right, midY), line);
    canvas.drawCircle(Offset(s.width / 2, midY), s.width * 0.26, line);

    final boxW = frame.width * 0.55;
    final boxH = s.height * 0.12;
    canvas.drawRect(Rect.fromLTWH((s.width - boxW) / 2, frame.top, boxW, boxH), line);
    canvas.drawRect(
        Rect.fromLTWH((s.width - boxW) / 2, frame.bottom - boxH, boxW, boxH), line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
