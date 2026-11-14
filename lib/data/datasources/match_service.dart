import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match_model.dart';

class MatchService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'matches';

  /// Flux temps réel des matchs, le plus récent en premier
  Stream<List<MatchModel>> getMatchesStream() {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => MatchModel.fromMap(doc.id, doc.data())).toList());
  }

  /// Enregistre un match (la date est posée par le serveur)
  Future<void> addMatch(MatchModel match) async {
    await _db.collection(_collection).add({
      ...match.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
