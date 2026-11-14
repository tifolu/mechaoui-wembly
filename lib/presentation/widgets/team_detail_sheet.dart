import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/team_palette.dart';
import '../../data/models/player_model.dart';
import '../../data/models/team_stats.dart';
import '../../providers/match_provider.dart';
import '../../providers/player_provider.dart';
import 'player_detail_sheet.dart';
import 'stat_tile.dart';

/// Carte détaillée d'une équipe (feuille qui monte du bas), aux couleurs de l'équipe.
Future<void> showTeamDetailSheet(BuildContext context, {required bool isNa7la}) {
  final matches = context.read<MatchProvider>();
  final stats = isNa7la ? matches.na7laStats : matches.blueStats;

  int count(Player p) => isNa7la ? p.na7laScore : p.blueScore;
  final top = [...context.read<PlayerProvider>().allPlayers].where((p) => count(p) > 0).toList()
    ..sort((a, b) => count(b).compareTo(count(a)));

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: _TeamSheet(isNa7la: isNa7la, stats: stats, topPlayers: top.take(5).toList()),
    ),
  );
}

class _TeamSheet extends StatelessWidget {
  final bool isNa7la;
  final TeamStats stats;
  final List<Player> topPlayers;

  const _TeamSheet({required this.isNa7la, required this.stats, required this.topPlayers});

  @override
  Widget build(BuildContext context) {
    final palette = isNa7la ? TeamPalette.na7la : TeamPalette.blue;
    final arabicName = isNa7la ? 'النحلة' : 'الذباب';
    final latinName = isNa7la ? 'Na7la Team' : 'Blue Team';
    int count(Player p) => isNa7la ? p.na7laScore : p.blueScore;
    final maxCount = topPlayers.isEmpty ? 1 : count(topPlayers.first);

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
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
            // ----- En-tête aux couleurs de l'équipe -----
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette.gradient,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: -20,
                    bottom: -34,
                    child: Icon(Icons.sports_soccer,
                        size: 150, color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  Column(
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
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.22),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
                            ),
                            child: const Icon(Icons.shield_rounded, color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                arabicName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
                                ),
                              ),
                              Text(
                                latinName,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13, letterSpacing: 1),
                              ),
                            ],
                          ),
                        ],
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
                  Center(child: _WinRing(rate: stats.winRate, palette: palette)),
                  if (stats.played == 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Center(
                        child: Text(
                          'لا توجد مباريات مسجلة بعد',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ),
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
                      StatTile(label: 'لعب', value: '${stats.played}', palette: palette),
                      StatTile(label: 'انتصار', value: '${stats.wins}', palette: palette),
                      StatTile(label: 'هزيمة', value: '${stats.losses}', palette: palette),
                      StatTile(label: 'تعادل', value: '${stats.draws}', palette: palette),
                      StatTile(
                          label: 'أهداف مسجلة', value: '${stats.goalsFor}', palette: palette),
                      StatTile(
                          label: 'أهداف مستقبلة',
                          value: '${stats.goalsAgainst}',
                          palette: palette),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _GoalDiffPill(diff: stats.goalDiff, palette: palette),

                  if (stats.form.isNotEmpty) ...[
                    _SectionLabel('آخر المباريات', palette),
                    Row(
                      children: [for (final r in stats.form) _FormChip(result: r)],
                    ),
                  ],

                  if (topPlayers.isNotEmpty) ...[
                    _SectionLabel('أبرز اللاعبين', palette),
                    for (var i = 0; i < topPlayers.length; i++)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => showPlayerDetailSheet(context, topPlayers[i]),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: palette.light,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                      color: palette.dark),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(topPlayers[i].name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: count(topPlayers[i]) / maxCount,
                                        minHeight: 6,
                                        backgroundColor: palette.light,
                                        valueColor: AlwaysStoppedAnimation(palette.main),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${count(topPlayers[i])}',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: palette.dark),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anneau animé du pourcentage de victoires.
class _WinRing extends StatelessWidget {
  final double rate;
  final TeamPalette palette;

  const _WinRing({required this.rate, required this.palette});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 130,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: (rate / 100).clamp(0.0, 1.0).toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 12,
              strokeCap: StrokeCap.round,
              backgroundColor: palette.light,
              valueColor: AlwaysStoppedAnimation(palette.main),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${rate.toStringAsFixed(1)}%',
                    style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w900, color: palette.dark),
                  ),
                  Text('نسبة الفوز',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalDiffPill extends StatelessWidget {
  final int diff;
  final TeamPalette palette;

  const _GoalDiffPill({required this.diff, required this.palette});

  @override
  Widget build(BuildContext context) {
    final color = diff > 0 ? Colors.green.shade700 : (diff < 0 ? Colors.red.shade600 : Colors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.swap_vert_rounded, color: color),
          const SizedBox(width: 8),
          const Text('فارق الأهداف', style: TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              diff > 0 ? '+$diff' : '$diff',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormChip extends StatelessWidget {
  final String result; // 'W', 'L', 'D'

  const _FormChip({required this.result});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (result) {
      'W' => ('ف', Colors.green.shade600),
      'L' => ('خ', Colors.red.shade500),
      _ => ('ت', Colors.grey.shade500),
    };
    return Container(
      width: 34,
      height: 34,
      margin: const EdgeInsetsDirectional.only(end: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(label,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final TeamPalette palette;

  const _SectionLabel(this.text, this.palette);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 20,
            decoration: BoxDecoration(
              color: palette.main,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}
