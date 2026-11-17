import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/player_model.dart';
import '../../providers/player_provider.dart';
import '../../providers/auth_provider.dart'; // Importation du fournisseur d'authentification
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
    final auth = context.watch<AuthProvider>(); // Écoute du statut admin
    final isAdmin = auth.isAdmin;

    final players = [...provider.allPlayers]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // Calcul global des matchs joués pour la jauge récapitulative en haut
    int totalNa7laMatches = 0;
    int totalBlueMatches = 0;
    for (var p in players) {
      totalNa7laMatches += p.na7laScore;
      totalBlueMatches += p.blueScore;
    }
    final int grandTotal = totalNa7laMatches + totalBlueMatches;
    final double na7laGlobalPercent = grandTotal == 0 ? 50 : (totalNa7laMatches / grandTotal) * 100;
    final double blueGlobalPercent = grandTotal == 0 ? 50 : 100 - na7laGlobalPercent;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        leading: const AppMenuButton(),
        title: const Text(
          'أولاد الجمعية',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryHeader,
      ),
      body: Column(
        children: [
          // Jauge globale de répartition des matchs joués (Na7la vs Blue)
          if (players.isNotEmpty)
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'نسبة الفوز لكل فريق',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                      ),
                      Text(
                        'المباريات : $grandTotal مباراة ',
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 12,
                      child: grandTotal == 0
                          ? Container(color: Colors.grey.shade300)
                          : Row(
                        children: [
                          if (totalNa7laMatches > 0)
                            Flexible(
                              flex: totalNa7laMatches,
                              child: Container(color: AppColors.na7laPrimary),
                            ),
                          if (totalBlueMatches > 0)
                            Flexible(
                              flex: totalBlueMatches,
                              child: Container(color: AppColors.bluePrimary),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.na7laPrimary, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text(
                            'Na7la : ${na7laGlobalPercent.toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.na7laDarkText),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.bluePrimary, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text(
                            'Blue : ${blueGlobalPercent.toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.blueDarkText),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Liste des joueurs avec leur jauge individuelle
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : players.isEmpty
                ? const Center(child: Text('Aucun joueur. Ajoutez-en avec le bouton +.'))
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
        backgroundColor: AppColors.primaryHeader,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Joueur',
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

    final double na7laPercent = total == 0 ? 50 : (na7laMatches / total) * 100;
    final double bluePercent = total == 0 ? 50 : 100 - na7laPercent;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bouton Modifier (Réservé aux Admin)
                IconButton(
                  icon: Icon(Icons.edit_outlined, size: 20, color: isAdmin ? Colors.grey : Colors.grey.shade300),
                  tooltip: 'Modifier',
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
                  icon: Icon(Icons.delete_outline, size: 20, color: isAdmin ? Colors.redAccent : Colors.red.shade100),
                  tooltip: 'Supprimer',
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
                const SizedBox(height: 6),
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
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.primaryHeader.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Image.asset(
        _getAssetPathForPosition(position),
        width: 24,
        height: 24,
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.sports_soccer, size: 24, color: Colors.grey),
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

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final n = int.tryParse(na7laCtrl.text) ?? 0;
        final b = int.tryParse(blueCtrl.text) ?? 0;
        final total = n + b;
        final pn = total == 0 ? 50 : (n * 100 / total).round();
        final bn = 100 - pn;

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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.primaryHeader,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.sports_soccer, color: Colors.white),
                const SizedBox(width: 10),
                Text(
                  player == null ? 'Nouveau Joueur' : 'Modifier le Joueur',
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
                    decoration: InputDecoration(
                      labelText: 'Nom du joueur',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      errorText: nameError,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: position,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Poste de jeu',
                      prefixIcon: const Icon(Icons.sports),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                                errorBuilder: (c, e, s) => const Icon(Icons.sports, size: 20),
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
                    'Historique des matchs par équipe :',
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
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aperçu de la jauge :',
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
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryHeader,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) {
                  setS(() => nameError = 'Le nom est obligatoire');
                  return;
                }
                HapticFeedback.mediumImpact();
                if (player == null) {
                  provider.addPlayer(name, position: position ?? '', na7la: n, blue: b);
                } else {
                  provider.updatePlayer(player.id,
                      name: name, position: position ?? '', na7la: n, blue: b);
                }
                Navigator.pop(ctx);
              },
              child: Text(player == null ? 'Ajouter' : 'Enregistrer'),
            ),
          ],
        );
      },
    ),
  );
}