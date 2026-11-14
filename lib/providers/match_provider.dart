import 'dart:async';
import 'package:flutter/material.dart';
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
  List<MatchModel> get completedMatches => _matches.where((m) => m.isCompleted).toList();

  TeamStats get na7laStats => TeamStats.fromMatches(completedMatches, isNa7la: true);
  TeamStats get blueStats => TeamStats.fromMatches(completedMatches, isNa7la: false);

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

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
