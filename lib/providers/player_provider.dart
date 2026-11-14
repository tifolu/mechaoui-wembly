import 'dart:async';
import 'package:flutter/material.dart';
import '../data/datasources/firestore_service.dart';
import '../data/models/player_model.dart';

enum SortOption {
  nameAsc,
  totalDesc,
  na7laDesc,
  blueDesc,
}

class PlayerProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  StreamSubscription<List<Player>>? _playersSubscription;

  List<Player> _allPlayers = [];
  String _searchQuery = '';
  SortOption _currentSort = SortOption.nameAsc;
  bool _isLoading = true;

  PlayerProvider() {
    _listenToPlayers();
  }

  // Getters
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  SortOption get currentSort => _currentSort;
  List<Player> get allPlayers => _allPlayers;

  /// Retourne la liste filtrée et triée prête pour l'affichage UI
  List<Player> get filteredAndSortedPlayers {
    // 1. Filtrage par recherche
    List<Player> result = _allPlayers.where((player) {
      return player.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    // 2. Tri selon l'option sélectionnée
    result.sort((a, b) {
      switch (_currentSort) {
        case SortOption.nameAsc:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case SortOption.totalDesc:
          return b.totalMatches.compareTo(a.totalMatches);
        case SortOption.na7laDesc:
          return b.na7laScore.compareTo(a.na7laScore);
        case SortOption.blueDesc:
          return b.blueScore.compareTo(a.blueScore);
      }
    });

    return result;
  }

  /// Écoute en temps réel les changements depuis Cloud Firestore
  void _listenToPlayers() {
    _playersSubscription = _firestoreService.getPlayersStream().listen(
          (playersList) {
        _allPlayers = playersList;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Erreur flux Firestore : $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Met à jour le texte de recherche
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Met à jour le critère de tri
  void setSortOption(SortOption option) {
    _currentSort = option;
    notifyListeners();
  }

  /// Incrémente ou décrémente un compteur (+1 / -1) avec protection contre les valeurs négatives
  Future<void> updateStat(Player player, String field, int delta) async {
    int currentValue = 0;
    switch (field) {
      case 'na7laScore':
        currentValue = player.na7laScore;
        break;
      case 'blueScore':
        currentValue = player.blueScore;
        break;
      case 'won':
        currentValue = player.won;
        break;
      case 'lost':
        currentValue = player.lost;
        break;
      case 'draws':
        currentValue = player.draws;
        break;
    }

    if (currentValue + delta >= 0) {
      await _firestoreService.updateStat(player.id, field, delta);
    }
  }

  /// Ajoute un nouveau joueur
  Future<void> addPlayer(String name,
      {String position = '', int na7la = 0, int blue = 0}) async {
    if (name.trim().isEmpty) return;
    await _firestoreService.addPlayer(
      name.trim(),
      position: position,
      na7la: na7la,
      blue: blue,
    );
  }

  /// Modifie le nom d'un joueur existant
  Future<void> editPlayerName(String playerId, String newName) async {
    if (newName.trim().isEmpty) return;
    await _firestoreService.updatePlayerName(playerId, newName.trim());
  }

  /// Met à jour la fiche d'un joueur (nom, poste, matchs Na7la / Blue)
  Future<void> updatePlayer(
      String playerId, {
        required String name,
        required String position,
        required int na7la,
        required int blue,
      }) async {
    if (name.trim().isEmpty) return;
    await _firestoreService.updatePlayer(
      playerId,
      name: name.trim(),
      position: position,
      na7la: na7la < 0 ? 0 : na7la,
      blue: blue < 0 ? 0 : blue,
    );
  }

  /// Supprime un joueur
  Future<void> deletePlayer(String playerId) async {
    await _firestoreService.deletePlayer(playerId);
  }

  /// Remet tous les scores à 0 tout en conservant les joueurs
  Future<void> resetAllScores() async {
    await _firestoreService.resetAllScores();
  }

  @override
  void dispose() {
    _playersSubscription?.cancel();
    super.dispose();
  }
}