import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/match_model.dart';

/// Affiche 420x720 : terrain vertical, Na7la en haut, Blue en bas (9 vs 9).
/// Le 1er joueur de chaque liste est placé comme gardien.
class MatchPosterWidget extends StatelessWidget {
  final MatchModel match;

  const MatchPosterWidget({super.key, required this.match});

  static const double _slotW = 84; // largeur réservée à chaque joueur
  static const double _markerH = 50;

  // Formation 1-3-3-2 dans UNE moitié (x: 0..1, y: 0 = but, 1 = ligne médiane)
  static const List<Offset> _formation = [
    Offset(0.5, 0.10), // gardien
    Offset(0.2, 0.32), Offset(0.5, 0.32), Offset(0.8, 0.32), // défense
    Offset(0.2, 0.56), Offset(0.5, 0.56), Offset(0.8, 0.56), // milieu
    Offset(0.33, 0.82), Offset(0.67, 0.82), // attaque
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 420,
      height: 720,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade800, Colors.green.shade900],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Text(
            match.title.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '⏰ ${match.time} | 🏟️ ${match.location}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 8),

          // Terrain
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
                  Column(
                    children: [
                      Expanded(
                        child: _buildHalf(
                          match.na7laPlayers,
                          isTop: true,
                          teamColor: AppColors.na7laPrimary,
                          label: 'NA7LA TEAM (${match.na7laPlayers.length})',
                          textColor: Colors.black,
                        ),
                      ),
                      Expanded(
                        child: _buildHalf(
                          match.bluePlayers,
                          isTop: false,
                          teamColor: AppColors.bluePrimary,
                          label: 'BLUE TEAM (${match.bluePlayers.length})',
                          textColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                 // Center(child: _buildScoreBadge()), // supprimer le score du centre du stade
                ],
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '#MechaouiWembly #Na7laVsBlue',
              style: TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                  fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }
/* widget du score 0-0 */
 /* Widget _buildScoreBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber, width: 1.5),
      ),
      child: Text(
        '${match.na7laScore}  -  ${match.blueScore}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
        ),
      ),
    );
  }
*/
  /// Une moitié de terrain : Na7la en haut (but en haut), Blue en bas (miroir).
  Widget _buildHalf(
      List<String> players, {
        required bool isTop,
        required Color teamColor,
        required String label,
        required Color textColor,
      }) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final h = c.maxHeight;

      final chip = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: teamColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
              color: textColor, fontWeight: FontWeight.bold, fontSize: 11),
        ),
      );

      return Stack(
        children: [
          Positioned(
            left: 8,
            top: isTop ? 6 : null,
            bottom: isTop ? null : 6,
            child: chip,
          ),
          if (players.isEmpty)
            const Center(
              child: Text(
                'En attente de sélection...',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontStyle: FontStyle.italic),
              ),
            ),
          for (var i = 0; i < players.length && i < _formation.length; i++)
            Positioned(
              left: _formation[i].dx * w - _slotW / 2,
              top: (isTop ? _formation[i].dy : 1 - _formation[i].dy) * h -
                  _markerH / 2,
              width: _slotW,
              child: _buildPlayerMarker(i + 1, players[i], teamColor, textColor),
            ),
        ],
      );
    });
  }

  /// Rond numéroté + nom du joueur (le nom rétrécit s'il est trop long).
  Widget _buildPlayerMarker(
      int number, String name, Color color, Color numberColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Text(
            '$number',
            style: TextStyle(
                color: numberColor, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(4),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tracés du terrain : bandes, contour, médiane, rond central, surfaces, buts.
class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.05);
    final bandH = s.height / 10;
    for (var i = 0; i < 10; i += 2) {
      canvas.drawRect(Rect.fromLTWH(0, i * bandH, s.width, bandH), stripe);
    }

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRect(Rect.fromLTWH(0, 0, s.width, s.height), line);
    canvas.drawLine(
        Offset(0, s.height / 2), Offset(s.width, s.height / 2), line);
    canvas.drawCircle(Offset(s.width / 2, s.height / 2), 45, line);
    canvas.drawCircle(Offset(s.width / 2, s.height / 2), 3,
        Paint()..color = Colors.white.withValues(alpha: 0.5));

    final boxW = s.width * 0.56, boxH = s.height * 0.15;
    final goalW = s.width * 0.26, goalH = s.height * 0.055;
    for (final top in [true, false]) {
      final boxY = top ? 0.0 : s.height - boxH;
      final goalY = top ? 0.0 : s.height - goalH;
      canvas.drawRect(
          Rect.fromLTWH((s.width - boxW) / 2, boxY, boxW, boxH), line);
      canvas.drawRect(
          Rect.fromLTWH((s.width - goalW) / 2, goalY, goalW, goalH), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}