import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/team_palette.dart';
import '../../data/models/team_stats.dart';

/// Tableau comparatif des 2 équipes : occupe toute la largeur de l'écran
/// (colonnes proportionnelles, pas de défilement horizontal). Chaque ligne est cliquable.
class TeamsComparisonTable extends StatelessWidget {
  final TeamStats na7la;
  final TeamStats blue;
  final VoidCallback onNa7laTap;
  final VoidCallback onBlueTap;

  const TeamsComparisonTable({
    super.key,
    required this.na7la,
    required this.blue,
    required this.onNa7laTap,
    required this.onBlueTap,
  });

  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFB45309);
  static const Color _navy = Color(0xFF0F172A);

  // Largeurs relatives : équipe, لعب, انتصار, هزيمة, تعادل, % الفوز
  static const List<int> _flex = [30, 12, 14, 14, 14, 20];
  static const List<String> _labels = ['الفريق', 'لعب', 'انتصار', 'هزيمة', 'تعادل', '% الفوز'];

  // ------------------------------------------------------------------
  // Halo dot (point avec auréole) — cohérent avec les autres écrans
  // ------------------------------------------------------------------
  Widget _buildHaloDot(Color color) {
    return Container(
      width: 16,
      height: 16,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.bluePrimary.withValues(alpha: 0.18),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bandeau dégradé sportif (Na7la -> Blue)
              Container(
                height: 4,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                  ),
                ),
              ),
              _header(),
              _row(stats: na7la, palette: TeamPalette.na7la, name: 'Na7la Team', onTap: onNa7laTap),
              Divider(height: 1, color: AppColors.bluePrimary.withValues(alpha: 0.10)),
              _row(stats: blue, palette: TeamPalette.blue, name: 'Blue Team', onTap: onBlueTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.navy, AppColors.navyLight]),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _labels.length; i++)
            Expanded(
              flex: _flex[i],
              child: Align(
                alignment: i == 0 ? AlignmentDirectional.centerStart : Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _labels[i],
                    style: TextStyle(
                      color: i == _labels.length - 1 ? _gold : Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row({
    required TeamStats stats,
    required TeamPalette palette,
    required String name,
    required VoidCallback onTap,
  }) {
    final rate = stats.winRate;
    final rateColor = rate >= 50
        ? Colors.green.shade700
        : (rate >= 30 ? Colors.orange.shade800 : Colors.red.shade600);

    Widget cell(int index, String text) => Expanded(
      flex: _flex[index],
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14,
              color: _navy,
            ),
          ),
        ),
      ),
    );

    return Material(
      color: palette.light.withValues(alpha: 0.30),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: palette.main, width: 4),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: _flex[0],
                child: Row(
                  children: [
                    _buildHaloDot(palette.main),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: palette.dark,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              cell(1, '${stats.played}'),
              cell(2, '${stats.wins}'),
              cell(3, '${stats.losses}'),
              cell(4, '${stats.draws}'),
              Expanded(
                flex: _flex[5],
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: rateColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border:
                        Border.all(color: rateColor.withValues(alpha: 0.30)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.emoji_events_rounded,
                              size: 12, color: rateColor),
                          const SizedBox(width: 3),
                          Text(
                            '${rate.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: rateColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}