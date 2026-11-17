import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/datasources/match_service.dart';
import '../data/models/match_model.dart';
import '../data/models/team_stats.dart';

class MatchProvider extends ChangeNotifier {
  final MatchService _service = MatchService();
  StreamSubscription<List<MatchModel>>? _subscription;

  List<MatchModel> _matches = [];
  bool _isLoading = true;

  MatchProvider() {
    _listen();
  }

  bool get isLoading => _isLoading;
  List<MatchModel> get matches => _matches;
  List<MatchModel> get completedMatches =>
      _matches.where((m) => m.isCompleted).toList();

  /// Retourne le dernier match complété (en supposant que _matches est trié par date décroissante)
  MatchModel? get latestCompletedMatch =>
      completedMatches.isNotEmpty ? completedMatches.first : null;

  TeamStats get na7laStats =>
      TeamStats.fromMatches(completedMatches, isNa7la: true);
  TeamStats get blueStats =>
      TeamStats.fromMatches(completedMatches, isNa7la: false);

  void _listen() {
    _subscription = _service.getMatchesStream().listen(
          (list) {
        _matches = list;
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

  Future<void> saveMatch(MatchModel match) => _service.addMatch(match);

  /// Enregistre un match avec une date et une heure personnalisées directement dans Firestore
  Future<void> saveMatchWithDate(MatchModel match, DateTime customDate) async {
    try {
      final String winner = match.na7laScore > match.blueScore
          ? 'na7la'
          : (match.blueScore > match.na7laScore ? 'blue' : 'draw');

      await FirebaseFirestore.instance.collection('matches').add({
        'title': match.title,
        'time': match.time,
        'na7laPlayers': match.na7laPlayers,
        'bluePlayers': match.bluePlayers,
        'na7laScore': match.na7laScore,
        'blueScore': match.blueScore,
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

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}