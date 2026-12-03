import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/player_model.dart';
import '../../providers/player_provider.dart';
import '../../providers/match_provider.dart';
import '../../providers/auth_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/player_dialogs.dart';

const List<String> kPlayerPositions = [
  'Gardien',
  'Défenseur',
  'Milieu',
  'Attaquant',
  'Polyvalent',
];

/// Écran « الملاعبية » : ajout, modification et suppression des joueurs.
class PlayersManagementScreen extends StatelessWidget {
  const PlayersManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final matchProvider = context.watch<MatchProvider>();
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    // Tri : par poste (ordre de kPlayerPositions) puis par nom
    int positionRank(String pos) {
      final idx = kPlayerPositions.indexOf(pos);
      return idx == -1 ? kPlayerPositions.length : idx;
    }

    final players = [...provider.allPlayers]
      ..sort((a, b) {
        final posCompare =
        positionRank(a.position).compareTo(positionRank(b.position));
        if (posCompare != 0) return posCompare;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    // ============================================================
    // Calcul DYNAMIQUE des victoires à partir de Firebase
    // (matchs complétés, comparaison na7laScore vs blueScore)
    // ============================================================
    final completedMatches = matchProvider.completedMatches;
    final int completedCount = completedMatches.length;

    int na7laWins = 0;
    int blueWins = 0;
    int draws = 0;
    for (var match in completedMatches) {
      if (match.na7laScore > match.blueScore) {
        na7laWins++;
      } else if (match.blueScore > match.na7laScore) {
        blueWins++;
      } else {
        draws++;
      }
    }

    final double na7laGlobalPercent =
    completedCount == 0 ? 0 : (na7laWins / completedCount) * 100;
    final double blueGlobalPercent =
    completedCount == 0 ? 0 : (blueWins / completedCount) * 100;
    final double drawsGlobalPercent =
    completedCount == 0 ? 0 : (draws / completedCount) * 100;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        leading: const AppMenuButton(),
        title: const Text(
          'أولاد الجمعية',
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
      body: Column(
        children: [
          // Jauge récapitulative des victoires (thème sombre « stade de nuit »)
          if (completedMatches.isNotEmpty)
            Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.accentGold.withValues(alpha: 0.45),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyDark.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 16,
                                  decoration: const BoxDecoration(
                                    borderRadius: BorderRadius.all(Radius.circular(4)),
                                    gradient: LinearGradient(
                                      colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'نسبة الفوز لكل فريق',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            // Compteur de matchs (jeton blanc translucide)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'المباريات : $completedCount مباراة ',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Barre segmentée : victoires Na7la / nuls / victoires Blue
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            height: 12,
                            child: completedCount == 0
                                ? Container(color: Colors.white.withValues(alpha: 0.15))
                                : Row(
                              children: [
                                if (na7laWins > 0)
                                  Flexible(
                                    flex: na7laWins,
                                    child: Container(color: AppColors.na7laPrimary),
                                  ),
                                if (draws > 0)
                                  Flexible(
                                    flex: draws,
                                    child: Container(color: Colors.grey.shade400),
                                  ),
                                if (blueWins > 0)
                                  Flexible(
                                    flex: blueWins,
                                    child: Container(color: AppColors.bluePrimary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Scoreboard sportif : plus clair que la carte (navy → navyLight)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.navy,
                                AppColors.navyLight,
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.accentGold.withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Victoires Na7la
                              Expanded(
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.emoji_events_rounded,
                                            size: 13, color: AppColors.na7laPrimary),
                                        SizedBox(width: 4),
                                        Text(
                                          'Na7la',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${na7laGlobalPercent.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.na7laPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Séparateur doré
                              Container(
                                width: 1,
                                height: 30,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      AppColors.accentGold.withValues(alpha: 0.7),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              // Matchs nuls
                              Expanded(
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.handshake_rounded,
                                            size: 13, color: AppColors.scaffoldBg),
                                        SizedBox(width: 4),
                                        Text(
                                          'تعادل',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${drawsGlobalPercent.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.scaffoldBg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Séparateur doré
                              Container(
                                width: 1,
                                height: 30,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      AppColors.accentGold.withValues(alpha: 0.7),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              // Victoires Blue
                              Expanded(
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.emoji_events_rounded,
                                            size: 13, color: AppColors.bluePrimary),
                                        SizedBox(width: 4),
                                        Text(
                                          'Blue',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${blueGlobalPercent.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.bluePrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Liste des joueurs avec leur jauge individuelle (triée par poste puis nom)
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : players.isEmpty
                ? const Center(child: Text(' تحبش تزيد ملاعبي ؟ :حاليا ماثمة حتى ملاعبي'))
                : ListView.builder(
              padding: const EdgeInsets.only(top: 0, bottom: 90),
              itemCount: players.length,
              itemBuilder: (_, i) => _PlayerTile(player: players[i], isAdmin: isAdmin),
            ),
          ),
        ],
      ),
      // Le bouton d'ajout n'est affiché qu'aux administrateurs
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
        onPressed: () => showPlayerForm(context),
        backgroundColor: AppColors.na7laPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_2_rounded, color: Colors.white),
        label: const Text('ملاعبي جديد',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      )
          : null,
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final Player player;
  final bool isAdmin;
  const _PlayerTile({required this.player, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    final na7laMatches = player.na7laScore;
    final blueMatches = player.blueScore;
    final total = player.totalMatches;

    // 0% pour les deux équipes si le joueur n'a joué aucun match
    final double na7laPercent = total == 0 ? 0 : (na7laMatches / total) * 100;
    final double bluePercent = total == 0 ? 0 : (blueMatches / total) * 100;

    final Color dominantAccent = na7laMatches > blueMatches
        ? AppColors.na7laPrimary
        : (blueMatches > na7laMatches ? AppColors.bluePrimary : AppColors.primaryHeader);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dominantAccent.withValues(alpha: 0.22),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.bluePrimary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _PositionAssetBadge(position: player.position),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          player.name,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.navyDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bouton Modifier (Réservé aux Admin)
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: isAdmin ? AppColors.bluePrimary : Colors.grey.shade300,
                  ),
                  tooltip: 'تغيير المعطيات',
                  visualDensity: VisualDensity.compact,
                  onPressed: isAdmin
                      ? () => showPlayerForm(context, player: player)
                      : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('غير مسموح: هذه العملية خاصة بالمسؤولين فقط')),
                    );
                  },
                ),
                // Bouton Supprimer (Réservé aux Admin)
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: isAdmin ? Colors.redAccent : Colors.red.shade100,
                  ),
                  tooltip: 'خرجوه م الجمعية',
                  visualDensity: VisualDensity.compact,
                  onPressed: isAdmin
                      ? () => PlayerDialogs.showDeleteConfirmDialog(context, player)
                      : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('غير مسموح: هذه العملية خاصة بالمسؤولين فقط')),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Jauge individuelle du joueur
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 10,
                    child: total == 0
                        ? Container(color: Colors.grey.shade300)
                        : Row(
                      children: [
                        if (na7laMatches > 0)
                          Flexible(
                            flex: na7laMatches,
                            child: Container(color: AppColors.na7laPrimary),
                          ),
                        if (blueMatches > 0)
                          Flexible(
                            flex: blueMatches,
                            child: Container(color: AppColors.bluePrimary),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Na7la : $na7laMatches (${na7laPercent.toStringAsFixed(0)}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.na7laDarkText,
                      ),
                    ),
                    Text(
                      'Blue : $blueMatches (${bluePercent.toStringAsFixed(0)}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.blueDarkText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget affichant l'image asset personnalisée selon le poste
class _PositionAssetBadge extends StatelessWidget {
  final String position;
  const _PositionAssetBadge({required this.position});

  String _getAssetPathForPosition(String pos) {
    switch (pos.toLowerCase()) {
      case 'gardien':
        return 'assets/images/gardien.png';
      case 'défenseur':
        return 'assets/images/defenseur.png';
      case 'attaquant':
        return 'assets/images/attaquant.png';
      case 'milieu':
        return 'assets/images/milieu.png';
      case 'polyvalent':
        return 'assets/images/polyvalent.png';
      default:
        return 'assets/images/polyvalent.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.na7laPrimary.withValues(alpha: 0.14),
            AppColors.bluePrimary.withValues(alpha: 0.14),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.bluePrimary.withValues(alpha: 0.18),
        ),
      ),
      child: Image.asset(
        _getAssetPathForPosition(position),
        width: 24,
        height: 24,
        errorBuilder: (_, _, _) => const Icon(Icons.sports_soccer, size: 24, color: Colors.grey),
      ),
    );
  }
}

/// Formulaire d'ajout ou de modification moderne et stylisé aux couleurs des équipes.
Future<void> showPlayerForm(BuildContext context, {Player? player}) {
  final provider = context.read<PlayerProvider>();
  final nameCtrl = TextEditingController(text: player?.name ?? '');
  final na7laCtrl = TextEditingController(text: '${player?.na7laScore ?? 0}');
  final blueCtrl = TextEditingController(text: '${player?.blueScore ?? 0}');
  String? position = kPlayerPositions.contains(player?.position) ? player!.position : null;
  String? nameError;

  // Ferme le dialog puis libère les contrôleurs une fois la transition terminée
  void closeDialog(BuildContext ctx) {
    final route = ModalRoute.of(ctx);
    Navigator.pop(ctx);
    route?.completed.then((_) {
      nameCtrl.dispose();
      na7laCtrl.dispose();
      blueCtrl.dispose();
    });
  }

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final n = int.tryParse(na7laCtrl.text) ?? 0;
        final b = int.tryParse(blueCtrl.text) ?? 0;
        final total = n + b;
        // 0% pour les deux équipes quand aucun match n'est saisi
        final pn = total == 0 ? 0 : (n * 100 / total).round();
        final bn = total == 0 ? 0 : (b * 100 / total).round();

        String getAssetForDropdown(String pos) {
          switch (pos.toLowerCase()) {
            case 'gardien': return 'assets/images/gardien.png';
            case 'défenseur': return 'assets/images/defenseur.png';
            case 'attaquant': return 'assets/images/attaquant.png';
            case 'milieu': return 'assets/images/milieu.png';
            default: return 'assets/images/polyvalent.png';
          }
        }

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.all(16),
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
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.sports_soccer, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  player == null ? 'ملاعبي جديد' : 'بدلو المعطيات',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),
                  TextField(
                    controller: nameCtrl,
                    autofocus: player == null,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) {
                      if (nameError != null) setS(() => nameError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'إسم الملاعبي',
                      prefixIcon: const Icon(Icons.person_outline, color: AppColors.bluePrimary),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.bluePrimary, width: 1.8),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      errorText: nameError,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: position,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'مركز الملاعبي',
                      prefixIcon: const Icon(Icons.sports, color: AppColors.na7laPrimary),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.na7laPrimary, width: 1.8),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      isDense: true,
                    ),
                    items: [
                      for (final p in kPlayerPositions)
                        DropdownMenuItem(
                          value: p,
                          child: Row(
                            children: [
                              Image.asset(
                                getAssetForDropdown(p),
                                width: 20,
                                height: 20,
                                errorBuilder: (_, _, _) => const Icon(Icons.sports, size: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(p),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (v) => position = v,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'قداش لعب من ماتش مع الفريقين:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: na7laCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setS(() {}),
                          decoration: InputDecoration(
                            labelText: 'Na7la',
                            prefixIcon: const Icon(Icons.shield, color: AppColors.na7laPrimary, size: 20),
                            filled: true,
                            fillColor: AppColors.na7laPrimary.withValues(alpha: 0.04),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: AppColors.na7laPrimary, width: 1.8),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: blueCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onChanged: (_) => setS(() {}),
                          decoration: InputDecoration(
                            labelText: 'Blue',
                            prefixIcon: const Icon(Icons.shield, color: AppColors.bluePrimary, size: 20),
                            filled: true,
                            fillColor: AppColors.bluePrimary.withValues(alpha: 0.04),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: AppColors.bluePrimary, width: 1.8),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Aperçu miniature de la jauge dans la modale
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.bluePrimary.withValues(alpha: 0.16)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'النسبة',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 10,
                            child: total == 0
                                ? Container(color: Colors.grey.shade300)
                                : Row(
                              children: [
                                if (n > 0)
                                  Flexible(
                                    flex: n,
                                    child: Container(color: AppColors.na7laPrimary),
                                  ),
                                if (b > 0)
                                  Flexible(
                                    flex: b,
                                    child: Container(color: AppColors.bluePrimary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('$pn%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.na7laDarkText)),
                            Text('$bn%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.blueDarkText)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                foregroundColor: Colors.grey.shade800,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => closeDialog(ctx),
              child: const Text(
                'مش لازم',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bluePrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) {
                  setS(() => nameError = 'إسم الملاعبي ضروري');
                  return;
                }
                // Refuse un nom déjà pris par un autre joueur
                final isDuplicate = provider.allPlayers.any((p) =>
                p.name.toLowerCase() == name.toLowerCase() &&
                    (player == null || p.id != player.id));
                if (isDuplicate) {
                  setS(() => nameError = 'هذا الإسم موجود مسبقا');
                  return;
                }
                HapticFeedback.mediumImpact();
                if (player == null) {
                  provider.addPlayer(name, position: position ?? '', na7la: n, blue: b);
                } else {
                  provider.updatePlayer(player.id,
                      name: name, position: position ?? '', na7la: n, blue: b);
                }
                closeDialog(ctx);
              },
              child: Text(
                player == null ? 'زيدو للقائمة' : 'تأكيد',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    ),
  );
}