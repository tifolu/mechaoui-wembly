import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../providers/player_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/player_detail_sheet.dart';
import '../widgets/player_dialogs.dart';
import '../widgets/team_detail_sheet.dart';
import '../widgets/teams_comparison_table.dart';

enum _SideResult { win, loss, draw }

class _PlayerStats {
  int na7laMatches = 0;
  int blueMatches = 0;
  int wins = 0;
  int losses = 0;
  int draws = 0;

  int get totalMatches => na7laMatches + blueMatches;
}

class _StatsAccumulator {
  final Map<String, _PlayerStats> statsByName = {};

  void addMatch(MatchModel match) {
    _SideResult na7laResult;
    _SideResult blueResult;
    if (match.na7laScore > match.blueScore) {
      na7laResult = _SideResult.win;
      blueResult = _SideResult.loss;
    } else if (match.na7laScore < match.blueScore) {
      na7laResult = _SideResult.loss;
      blueResult = _SideResult.win;
    } else {
      na7laResult = _SideResult.draw;
      blueResult = _SideResult.draw;
    }

    for (var name in match.na7laPlayers) {
      final stats = statsByName.putIfAbsent(name, () => _PlayerStats());
      stats.na7laMatches++;
      _applyResult(stats, na7laResult);
    }
    for (var name in match.bluePlayers) {
      final stats = statsByName.putIfAbsent(name, () => _PlayerStats());
      stats.blueMatches++;
      _applyResult(stats, blueResult);
    }
  }

  static void _applyResult(_PlayerStats stats, _SideResult result) {
    switch (result) {
      case _SideResult.win:
        stats.wins++;
      case _SideResult.loss:
        stats.losses++;
      case _SideResult.draw:
        stats.draws++;
    }
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _playerFilter = 'all'; // 'all', 'na7la', 'blue'

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final matches = context.watch<MatchProvider>();

    // Uniquement les matchs complétés, cohérent avec le tableau des équipes
    final completedMatches = matches.completedMatches;

    // Calculer dynamiquement les statistiques de chaque joueur à partir des matchs
    final acc = _StatsAccumulator();
    for (var match in completedMatches) {
      acc.addMatch(match);
    }

    // Mettre à jour chaque joueur avec les statistiques réellement calculées
    final players = provider.allPlayers.map((player) {
      final stats = acc.statsByName[player.name];
      return player.copyWith(
        na7laScore: stats?.na7laMatches ?? 0,
        blueScore: stats?.blueMatches ?? 0,
        won: stats?.wins ?? 0,
        lost: stats?.losses ?? 0,
        draws: stats?.draws ?? 0,
      );
    }).toList();

    final displayedPlayers = players.where((player) {
      final int na7laCount = player.na7laScore;
      final int blueCount = player.blueScore;

      if (_playerFilter == 'na7la') return na7laCount > blueCount;
      if (_playerFilter == 'blue') return blueCount > na7laCount;
      return true;
    }).toList();

    displayedPlayers.sort((a, b) {
      final compare = b.won.compareTo(a.won);
      if (compare != 0) return compare;
      return b.totalMatches.compareTo(a.totalMatches);
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          leading: const AppMenuButton(),
          title: const Text(
            'الإحصائيات و التحاليل',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.bluePrimary,
                  AppColors.primaryHeader,
                  AppColors.na7laPrimary,
                ],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
            ),
          ),
          backgroundColor: AppColors.primaryHeader,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==========================================
              // 1. TABLEAU COMPARATIF DES 2 ÉQUIPES (pleine largeur, données Firebase)
              // ==========================================
              const Text(
                'مباريات النحلة و الذباب في أرقام ...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy),
              ),
              const SizedBox(height: 10),
              if (matches.isLoading)
                const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                TeamsComparisonTable(
                  na7la: matches.na7laStats,
                  blue: matches.blueStats,
                  onNa7laTap: () => showTeamDetailSheet(context, isNa7la: true),
                  onBlueTap: () => showTeamDetailSheet(context, isNa7la: false),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.touch_app_rounded, size: 15, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    'اضغط على فريق أو لاعب لعرض التفاصيل',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              if (!matches.isLoading && matches.completedMatches.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'لا توجد مباريات مسجلة بعد : احفظ مباراة من صفحة التشكيلة.',
                    style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                  ),
                ),

              const SizedBox(height: 25),

              // ==========================================
              // 2. STATISTIQUES PAR JOUEURS + FILTRES
              // ==========================================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إحصائيات اللاعبين ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy),
                  ),
                  DropdownButton<String>(
                    value: _playerFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('الناس الكل', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'na7la', child: Text('الي لعبو مع النحلة', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'blue', child: Text('الي لعبو مع الذباب', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _playerFilter = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),

              TextField(
                onChanged: (val) => provider.setSearchQuery(val),
                decoration: InputDecoration(
                  hintText: 'وينو الملاعبي ...',
                  prefixIcon: const Icon(Icons.search),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),

              provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : displayedPlayers.isEmpty
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('لا توجد نتائج مطابقة.', style: TextStyle(color: Colors.grey)),
                ),
              )
                  : Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Material(
                    color: Colors.white,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayedPlayers.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final player = displayedPlayers[index];
                        final int na7laCount = player.na7laScore;
                        final int blueCount = player.blueScore;

                        // Étoile aux couleurs de l'équipe la plus jouée
                        Icon starIcon;
                        if (na7laCount > blueCount) {
                          starIcon = const Icon(Icons.star, color: AppColors.na7laPrimary, size: 20);
                        } else if (na7laCount < blueCount) {
                          starIcon = const Icon(Icons.star, color: AppColors.bluePrimary, size: 20);
                        } else {
                          starIcon = const Icon(Icons.star_border, color: Colors.grey, size: 20);
                        }

                        return ListTile(
                          onTap: () => showPlayerDetailSheet(context, player),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.navyLight.withValues(alpha: 0.2),
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy),
                            ),
                          ),
                          title: Text(
                            player.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 3),
                              Text(
                                'المجموع: ${player.totalMatches} مباراة',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _StatBadge(
                                    label: 'انتصار: ${player.won}',
                                    background: Colors.green.withValues(alpha: 0.10),
                                    color: Colors.green.shade800,
                                  ),
                                  const SizedBox(width: 6),
                                  _StatBadge(
                                    label: 'هزيمة: ${player.lost}',
                                    background: Colors.red.withValues(alpha: 0.10),
                                    color: Colors.red.shade700,
                                  ),
                                  const SizedBox(width: 6),
                                  _StatBadge(
                                    label: 'تعادل: ${player.draws}',
                                    background: Colors.orange.withValues(alpha: 0.10),
                                    color: Colors.orange.shade800,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Na7la: $na7laCount',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.na7laDarkText),
                                  ),
                                  Text(
                                    'Blue: $blueCount',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.blueDarkText),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              starIcon,
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => PlayerDialogs.showAddPlayerDialog(context),
          backgroundColor: AppColors.na7laPrimary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('لاعب جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color color;

  const _StatBadge({
    required this.label,
    required this.background,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}