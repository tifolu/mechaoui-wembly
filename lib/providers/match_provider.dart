import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/match_model.dart';
import '../data/models/team_stats.dart';

class MatchProvider extends ChangeNotifier {
  StreamSubscription<QuerySnapshot>? _subscription;

  List<MatchModel> _matches = [];
  bool _isLoading = true;

  MatchProvider() {
    _listen();
  }

  bool get isLoading => _isLoading;
  List<MatchModel> get matches => _matches;
  List<MatchModel> get completedMatches =>
      _matches.where((m) => m.isCompleted).toList();
  List<MatchModel> get pendingMatches =>
      _matches.where((m) => !m.isCompleted).toList();

  /// Retourne le dernier match complété (le plus récent grâce au tri Firestore)
  MatchModel? get latestCompletedMatch =>
      completedMatches.isNotEmpty ? completedMatches.first : null;

  TeamStats get na7laStats =>
      TeamStats.fromMatches(completedMatches, isNa7la: true);
  TeamStats get blueStats =>
      TeamStats.fromMatches(completedMatches, isNa7la: false);

  void _listen() {
    _subscription = FirebaseFirestore.instance
        .collection('matches')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
        _matches = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return MatchModel.fromMap(doc.id, data);
        }).toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Erreur flux matchs : $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> saveMatch(MatchModel match) async {
    await saveMatchWithDate(match, match.createdAt ?? DateTime.now());
  }

  /// Enregistre un match avec une date et une heure personnalisées directement dans Firestore
  Future<void> saveMatchWithDate(MatchModel match, DateTime customDate) async {
    try {
      final int effectiveNa7la = match.isCompleted ? match.na7laScore : 0;
      final int effectiveBlue = match.isCompleted ? match.blueScore : 0;
      final String winner = !match.isCompleted
          ? 'pending'
          : (effectiveNa7la > effectiveBlue
          ? 'na7la'
          : (effectiveBlue > effectiveNa7la ? 'blue' : 'draw'));

      await FirebaseFirestore.instance.collection('matches').add({
        'title': match.title,
        'time': match.time,
        'na7laPlayers': match.na7laPlayers,
        'bluePlayers': match.bluePlayers,
        'na7laScore': effectiveNa7la,
        'blueScore': effectiveBlue,
        'teamAWinner': winner,
        'notes': '',
        'isCompleted': match.isCompleted,
        'createdAt': Timestamp.fromDate(customDate),
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur lors de l\'enregistrement du match avec date : $e');
      rethrow;
    }
  }

  /// Valide un match existant : passe l'état à "منتهية" (isCompleted = true) et enregistre le score obtenu
  Future<void> validateMatchScore({
    required String matchId,
    required int na7laScore,
    required int blueScore,
  }) async {
    if (matchId.isEmpty) return;

    try {
      final String winner = na7laScore > blueScore
          ? 'na7la'
          : (blueScore > na7laScore ? 'blue' : 'draw');

      await FirebaseFirestore.instance.collection('matches').doc(matchId).update({
        'na7laScore': na7laScore,
        'blueScore': blueScore,
        'teamAWinner': winner,
        'isCompleted': true,
      });
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur lors de la validation du match : $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}