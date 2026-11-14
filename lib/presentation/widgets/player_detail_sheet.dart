import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/team_palette.dart';
import '../../data/models/player_model.dart';
import '../../providers/player_provider.dart';
import 'stat_tile.dart';
import 'team_share_gauge.dart';

/// Carte détaillée d'un joueur : couleurs de l'équipe avec laquelle il joue le plus.
Future<void> showPlayerDetailSheet(BuildContext context, Player player) {
  final all = [...context.read<PlayerProvider>().allPlayers]
    ..sort((a, b) => b.totalMatches.compareTo(a.totalMatches));
  final rank = all.indexWhere((p) => p.id == player.id) + 1;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: _PlayerSheet(player: player, rank: rank, totalPlayers: all.length),
    ),
  );
}

class _PlayerSheet extends StatelessWidget {
  final Player player;
  final int rank;
  final int totalPlayers;

  const _PlayerSheet({required this.player, required this.rank, required this.totalPlayers});

  @override
  Widget build(BuildContext context) {
    final na7la = player.na7laScore;
    final blue = player.blueScore;

    final palette = na7la > blue
        ? TeamPalette.na7la
        : (blue > na7la ? TeamPalette.blue : TeamPalette.neutral);
    final edge = na7la > blue
        ? 'أفضلية النحلة'
        : (blue > na7la ? 'أفضلية الذباب' : 'متوازن');

    final results = player.won + player.lost + player.draws;
    final winRate = results == 0 ? 0.0 : player.won / results;
    final initial = player.name.trim().isEmpty ? '?' : player.name.trim()[0].toUpperCase();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: controller,
          padding: EdgeInsets.zero,
          children: [
            // ----- En-tête -----
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette.gradient,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Colors.white54, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
                          ],
                        ),
                        child: Text(
                          initial,
                          style: TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w900, color: palette.dark),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              player.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _HeaderPill(
                                  icon: Icons.sports,
                                  text: player.position.isEmpty ? 'غير محدد' : player.position,
                                ),
                                _HeaderPill(icon: Icons.flag_rounded, text: edge),
                                if (rank > 0)
                                  _HeaderPill(
                                    icon: Icons.emoji_events_rounded,
                                    text: '#$rank / $totalPlayers',
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ----- Corps -----
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('المشاركة مع الفريقين',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.navy)),
                  const SizedBox(height: 12),
                  TeamShareGauge(na7laScore: na7la, blueScore: blue, height: 26),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('النحلة : $na7la',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: AppColors.na7laDarkText)),
                      Text('الذباب : $blue',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: AppColors.blueDarkText)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.25,
                    children: [
                      StatTile(label: 'المجموع', value: '${player.totalMatches}', palette: palette),
                      StatTile(label: 'مع النحلة', value: '$na7la', palette: TeamPalette.na7la),
                      StatTile(label: 'مع الذباب', value: '$blue', palette: TeamPalette.blue),
                      StatTile(label: 'انتصار', value: '${player.won}', palette: palette),
                      StatTile(label: 'هزيمة', value: '${player.lost}', palette: palette),
                      StatTile(label: 'تعادل', value: '${player.draws}', palette: palette),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('نسبة الفوز',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.navy)),
                      Text('${(winRate * 100).toStringAsFixed(1)}%',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900, color: palette.dark)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: winRate,
                      minHeight: 12,
                      backgroundColor: palette.light,
                      valueColor: AlwaysStoppedAnimation(palette.main),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeaderPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
