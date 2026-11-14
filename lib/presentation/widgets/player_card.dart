import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/player_model.dart';
import '../../providers/player_provider.dart';
import 'player_dialogs.dart';

class PlayerCard extends StatelessWidget {
  final Player player;

  const PlayerCard({super.key, required this.player});

  void _handleStatChange(BuildContext context, String field, int delta) {
    HapticFeedback.lightImpact(); // Retour haptique tactile
    context.read<PlayerProvider>().updateStat(player, field, delta);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne 1 : Nom du joueur, Total Matchs et actions (Éditer/Supprimer)
            Row(
              children: [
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.totalPurple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Total: ${player.totalMatches}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.totalPurple,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.grey),
                  onPressed: () => PlayerDialogs.showEditPlayerDialog(context, player),
                  tooltip: 'Modifier',
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                  onPressed: () => PlayerDialogs.showDeleteConfirmDialog(context, player),
                  tooltip: 'Supprimer',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Ligne 2 : Zones Na7la Team (Jaune) et Blue Team (Bleu)
            Row(
              children: [
                Expanded(
                  child: _buildTeamCounter(
                    context: context,
                    title: 'Na7la Team',
                    score: player.na7laScore,
                    bgColor: AppColors.na7laLightBg,
                    borderColor: AppColors.na7laPrimary,
                    textColor: AppColors.na7laDarkText,
                    field: 'na7laScore',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildTeamCounter(
                    context: context,
                    title: 'Blue Team',
                    score: player.blueScore,
                    bgColor: AppColors.blueLightBg,
                    borderColor: AppColors.bluePrimary,
                    textColor: AppColors.blueDarkText,
                    field: 'blueScore',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Ligne 3 : Gagnés / Perdus / Nuls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMiniStat(context, 'Gagnés', player.won, 'won', Colors.green.shade700),
                _buildMiniStat(context, 'Perdus', player.lost, 'lost', Colors.red.shade700),
                _buildMiniStat(context, 'Nuls', player.draws, 'draws', Colors.orange.shade800),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamCounter({
    required BuildContext context,
    required String title,
    required int score,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required String field,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _circleBtn(
                icon: Icons.remove,
                color: Colors.red.shade600,
                onTap: () => _handleStatChange(context, field, -1),
              ),
              Text(
                '$score',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                ),
              ),
              _circleBtn(
                icon: Icons.add,
                color: Colors.green.shade600,
                onTap: () => _handleStatChange(context, field, 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(
      BuildContext context,
      String label,
      int value,
      String field,
      Color accentColor,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => _handleStatChange(context, field, -1),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.remove_circle_outline, size: 18, color: Colors.red),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
                Text(
                  '$value',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: accentColor),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => _handleStatChange(context, field, 1),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.add_circle_outline, size: 18, color: Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn({required IconData icon, required Color color, required VoidCallback onTap}) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}