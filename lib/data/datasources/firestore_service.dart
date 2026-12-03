import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/player_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'players';

  // Liste initiale des 40 joueurs (tous à 0)
  static const List<String> defaultPlayerNames = [
    "3assoul", "3omar", "Ahmed / A7med", "Anis yassin", "Aniss / Aniss2",
    "Aymen", "Brayek", "Dhafer", "Elyess", "Fawzi",
    "Faycel", "Hamza", "Helmi", "Houssem", "Iheb",
    "Karim", "Lotfi", "Lotfi na7la", "Majdi", "Marwen",
    "Meddeb", "Mohamed", "Mon3em", "Mouldi", "Mourad",
    "Na3im", "Nijawi", "Oussema", "Rabi3", "Rakrouki",
    "ridha", "Ryadh", "Sar7an", "Sla7", "Tawfik",
    "Tmim", "Wajdi / Wa7id", "Wissem", "Ya3koubi", "Yassin"
  ];

  /// Étape 3 : Pré-charge la liste par défaut si la collection Firestore est vide.
  /// IDs déterministes (dérivés du nom) : même exécutée deux fois
  /// simultanément, l'initialisation ne peut plus créer de doublons.
  Future<void> initializeDefaultPlayersIfEmpty() async {
    final snapshot = await _db.collection(_collection).limit(1).get();

    // Si aucun document n'existe encore dans la base
    if (snapshot.docs.isEmpty) {
      final WriteBatch batch = _db.batch();

      for (String playerName in defaultPlayerNames) {
        // Firestore interdit '/' dans les IDs de documents
        // (noms concernés : "Ahmed / A7med", "Aniss / Aniss2", "Wajdi / Wa7id")
        final docId = playerName.replaceAll('/', '-').trim();
        final docRef = _db.collection(_collection).doc(docId);
        batch.set(docRef, {
          'name': playerName,
          'position': '',
          'na7laScore': 0,
          'blueScore': 0,
          'won': 0,
          'lost': 0,
          'draws': 0,
        });
      }

      await batch.commit();
    }
  }

  /// Nettoyage unique : supprime les doublons existants (garde le premier
  /// document rencontré pour chaque nom). À appeler une seule fois depuis
  /// main() puis à retirer.
  Future<void> removeDuplicatePlayers() async {
    final snapshot = await _db.collection(_collection).get();
    final seen = <String>{};
    final WriteBatch batch = _db.batch();
    var duplicates = 0;

    for (final doc in snapshot.docs) {
      final name =
      (doc.data()['name'] as String? ?? '').trim().toLowerCase();
      if (name.isEmpty || !seen.add(name)) {
        batch.delete(doc.reference);
        duplicates++;
      }
    }

    if (duplicates > 0) {
      await batch.commit();
      debugPrint('removeDuplicatePlayers : $duplicates doublon(s) supprimé(s)');
    }
  }

  /// Flux temps réel de tous les joueurs
  Stream<List<Player>> getPlayersStream() {
    return _db.collection(_collection).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Player.fromFirestore(doc)).toList();
    });
  }

  /// Ajouter un nouveau joueur
  Future<void> addPlayer(String name,
      {String position = '', int na7la = 0, int blue = 0}) async {
    await _db.collection(_collection).add({
      'name': name,
      'position': position,
      'na7laScore': na7la,
      'blueScore': blue,
      'won': 0,
      'lost': 0,
      'draws': 0,
    });
  }

  /// Incrémenter ou décrémenter un compteur de manière atomique (+1 / -1)
  Future<void> updateStat(String playerId, String field, int delta) async {
    await _db.collection(_collection).doc(playerId).update({
      field: FieldValue.increment(delta),
    });
  }

  /// Modifier le nom d'un joueur
  Future<void> updatePlayerName(String playerId, String newName) async {
    await _db.collection(_collection).doc(playerId).update({
      'name': newName,
    });
  }

  /// Modifier la fiche complète d'un joueur (nom, poste, matchs Na7la / Blue)
  Future<void> updatePlayer(
      String playerId, {
        required String name,
        required String position,
        required int na7la,
        required int blue,
      }) async {
    await _db.collection(_collection).doc(playerId).update({
      'name': name,
      'position': position,
      'na7laScore': na7la,
      'blueScore': blue,
    });
  }

  /// Supprimer un joueur
  Future<void> deletePlayer(String playerId) async {
    await _db.collection(_collection).doc(playerId).delete();
  }

  /// Réinitialiser tous les scores à 0 tout en gardant les noms des joueurs
  Future<void> resetAllScores() async {
    final snapshot = await _db.collection(_collection).get();
    final WriteBatch batch = _db.batch();

    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {
        'na7laScore': 0,
        'blueScore': 0,
        'won': 0,
        'lost': 0,
        'draws': 0,
      });
    }

    await batch.commit();
  }
}