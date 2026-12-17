import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/auth_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/player_detail_sheet.dart';
import '../widgets/team_detail_sheet.dart';
import '../widgets/teams_comparison_table.dart';
import 'players_management_screen.dart' show showPlayerForm;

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

  void addMatch(MatchModel match, String Function(String) canonicalize) {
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
      final stats =
      statsByName.putIfAbsent(canonicalize(name), () => _PlayerStats());
      stats.na7laMatches++;
      _applyResult(stats, na7laResult);
    }
    for (var name in match.bluePlayers) {
      final stats =
      statsByName.putIfAbsent(canonicalize(name), () => _PlayerStats());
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
  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFB45309);

  String _playerFilter = 'all'; // 'all', 'na7la', 'blue'

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Colors.white,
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
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final matches = context.watch<MatchProvider>();
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    // Uniquement les matchs complétés, cohérent avec le tableau des équipes
    final completedMatches = matches.completedMatches;

    // Calculer dynamiquement les statistiques de chaque joueur à partir des
    // matchs, en résolvant les alias vers le nom canonique
    final acc = _StatsAccumulator();
    for (var match in completedMatches) {
      acc.addMatch(match, provider.canonicalName);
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

    // La recherche est réellement appliquée à la liste
    final String searchQuery = provider.searchQuery.toLowerCase();

    final displayedPlayers = players.where((player) {
      final int na7laCount = player.na7laScore;
      final int blueCount = player.blueScore;

      if (_playerFilter == 'na7la') return na7laCount > blueCount;
      if (_playerFilter == 'blue') return blueCount > na7laCount;
      return true;
    }).where((player) {
      return player.name.toLowerCase().contains(searchQuery);
    }).toList();

    // Tri : nombre de matchs joués décroissant (départage : victoires)
    displayedPlayers.sort((a, b) {
      final compare = b.totalMatches.compareTo(a.totalMatches);
      if (compare != 0) return compare;
      return b.won.compareTo(a.won);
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
              const _SectionHeader(title: 'مباريات النحلة و الذباب في أرقام ...'),
              const SizedBox(height: 10),
              if (matches.isLoading)
                Container(
                  height: 120,
                  decoration: _cardDecoration,
                  child: const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.bluePrimary),
                  ),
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
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          size: 14, color: Colors.orange.shade800),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'لا توجد مباريات مسجلة بعد : احفظ مباراة من صفحة التشكيلة.',
                          style: TextStyle(
                              fontSize: 12, color: Colors.orange.shade800),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 25),

              // ==========================================
              // 2. STATISTIQUES PAR JOUEURS + FILTRES
              // ==========================================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SectionHeader(title: 'إحصائيات اللاعبين'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.bluePrimary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: DropdownButton<String>(
                      value: _playerFilter,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.expand_more_rounded,
                          size: 18, color: AppColors.bluePrimary),
                      items: const [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text('الناس الكل',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy)),
                        ),
                        DropdownMenuItem(
                          value: 'na7la',
                          child: Text('الي لعبو مع النحلة',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy)),
                        ),
                        DropdownMenuItem(
                          value: 'blue',
                          child: Text('الي لعبو مع الذباب',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy)),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _playerFilter = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Recherche stylée aux couleurs du club
              TextField(
                onChanged: (val) => provider.setSearchQuery(val),
                decoration: InputDecoration(
                  hintText: 'وينو الملاعبي ...',
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIcon:
                  const Icon(Icons.search_rounded, color: AppColors.bluePrimary),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 0, horizontal: 12),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.bluePrimary, width: 1.6),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                        color: AppColors.bluePrimary.withValues(alpha: 0.2)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              provider.isLoading
                  ? const Center(
                child: CircularProgressIndicator(
                    color: AppColors.bluePrimary),
              )
                  : displayedPlayers.isEmpty
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sports_soccer_rounded,
                          size: 44, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      Text(
                        'لا توجد نتائج مطابقة.',
                        style:
                        TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              )
                  : Container(
                decoration: _cardDecoration,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Material(
                    color: Colors.white,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayedPlayers.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color:
                        AppColors.bluePrimary.withValues(alpha: 0.08),
                      ),
                      itemBuilder: (context, index) {
                        final player = displayedPlayers[index];
                        final int na7laCount = player.na7laScore;
                        final int blueCount = player.blueScore;

                        // Étoile aux couleurs de l'équipe la plus jouée
                        Icon starIcon;
                        if (na7laCount > blueCount) {
                          starIcon = const Icon(Icons.star_rounded,
                              color: AppColors.na7laPrimary, size: 20);
                        } else if (na7laCount < blueCount) {
                          starIcon = const Icon(Icons.star_rounded,
                              color: AppColors.bluePrimary, size: 20);
                        } else {
                          starIcon = Icon(Icons.star_border_rounded,
                              color: Colors.grey.shade400, size: 20);
                        }

                        return ListTile(
                          onTap: () =>
                              showPlayerDetailSheet(context, player),
                          title: Text(
                            player.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppColors.navyDark,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 3),
                              Text(
                                'المجموع: ${player.totalMatches} مباراة',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 5),
                              // Wrap : les badges passent à la ligne si l'écran est étroit (plus d'overflow)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _StatBadge(
                                    icon: Icons.emoji_events_rounded,
                                    label: 'انتصار: ${player.won}',
                                    background: const Color(0xFF22C55E)
                                        .withValues(alpha: 0.10),
                                    color: const Color(0xFF166534),
                                  ),
                                  _StatBadge(
                                    icon: Icons.close_rounded,
                                    label: 'هزيمة: ${player.lost}',
                                    background: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.10),
                                    color: const Color(0xFF991B1B),
                                  ),
                                  _StatBadge(
                                    icon: Icons.handshake_rounded,
                                    label: 'تعادل: ${player.draws}',
                                    background: _gold
                                        .withValues(alpha: 0.12),
                                    color: _goldDark,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              // Mini jauge de répartition Na7la / Blue
                              _TeamUsageBar(
                                na7laCount: na7laCount,
                                blueCount: blueCount,
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color:
                                          AppColors.na7laPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$na7laCount',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.na7laDarkText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.bluePrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$blueCount',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.blueDarkText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(width: 10),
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
        // Le bouton « لاعب جديد » n'est affiché qu'aux administrateurs
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
          onPressed: () => showPlayerForm(context),
          backgroundColor: AppColors.na7laPrimary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('لاعب جديد',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
        )
            : null,
      ),
    );
  }
}

/// Titre de section avec la barre dégradée aux couleurs des deux équipes
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(4)),
            gradient: LinearGradient(
              colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
      ],
    );
  }
}

/// Mini jauge de répartition des matchs Na7la / Blue d'un joueur
class _TeamUsageBar extends StatelessWidget {
  final int na7laCount;
  final int blueCount;

  const _TeamUsageBar({required this.na7laCount, required this.blueCount});

  @override
  Widget build(BuildContext context) {
    final int total = na7laCount + blueCount;

    return Container(
      width: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.navy.withValues(alpha: 0.10),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 7,
          child: total == 0
              ? Container(color: Colors.grey.shade200)
              : Row(
            children: [
              if (na7laCount > 0)
                Flexible(
                  flex: na7laCount,
                  child: Container(color: AppColors.na7laPrimary),
                ),
              if (blueCount > 0)
                Flexible(
                  flex: blueCount,
                  child: Container(color: AppColors.bluePrimary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color color;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}