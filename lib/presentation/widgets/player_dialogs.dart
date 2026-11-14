import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/models/player_model.dart';
import '../../providers/player_provider.dart';

class PlayerDialogs {
  /// Boîte de dialogue pour ajouter un nouveau joueur
  static void showAddPlayerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final na7laController = TextEditingController(text: '0');
    final blueController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau Joueur'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nom du joueur',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: na7laController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Na7la Team',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: blueController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Blue Team',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                HapticFeedback.mediumImpact();
                context.read<PlayerProvider>().addPlayer(
                  name,
                  na7la: int.tryParse(na7laController.text) ?? 0,
                  blue: int.tryParse(blueController.text) ?? 0,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  /// Boîte de dialogue pour éditer le nom d'un joueur
  static void showEditPlayerDialog(BuildContext context, Player player) {
    final nameController = TextEditingController(text: player.name);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier le nom'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nom du joueur',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                HapticFeedback.lightImpact();
                context.read<PlayerProvider>().editPlayerName(player.id, newName);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  /// Alerte de confirmation avant suppression
  static void showDeleteConfirmDialog(BuildContext context, Player player) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le joueur ?'),
        content: Text('Voulez-vous vraiment supprimer "${player.name}" de la liste ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              HapticFeedback.heavyImpact();
              context.read<PlayerProvider>().deletePlayer(player.id);
              Navigator.pop(ctx);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  /// Alerte de confirmation avant réinitialisation générale
  static void showResetConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Réinitialiser tous les scores ?'),
        content: const Text(
          'Tous les compteurs (Na7la, Blue, Gagnés, Perdus, Nuls) seront remis à 0. Les noms des joueurs seront conservés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              HapticFeedback.heavyImpact();
              context.read<PlayerProvider>().resetAllScores();
              Navigator.pop(ctx);
            },
            child: const Text('Tout remettre à 0'),
          ),
        ],
      ),
    );
  }
}