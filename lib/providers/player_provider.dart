import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  StreamSubscription<QuerySnapshot>? _matchesSubscription;

  /// Correspondance alias -> nom canonique.
  /// Clés en minuscules, valeurs = nom d'affichage officiel du joueur.
  static const Map<String, String> _playerAliases = {
    // Karim
    'ya3koubi': 'Karim',
    // Majdi
    'ka3bi': 'Majdi',
    // Sar7an
    'messi': 'Sarhan',
    'sar7an': 'Sarhan',
    // Lotfi na7la
    'rouge': 'Lotfi na7la',
    // Ahmed
    'a7med': 'Ahmed',
    'bouhmid': 'Ahmed',
    // Abderrahim
    'abderrahim': 'Abderrahim',
    'adberrahim': 'Abderrahim',
    'rhouma': 'Abderrahim',
    '3db rahim': 'Abderrahim',
    // Anis 1
    'anis 1': 'Anis',
    // Anis 2

    'anis yassin': 'Anis 2',
    'aniss / aniss2': 'Anis 2',
    // Houssem
    'ghoul': 'Houssem',
    // 3omar
    '3omar': 'Omar',
    // Tawfik
    'meddeb': 'Tawfik',
    // Rabii
    'rabi3': 'Rabii',
    'tmim':'Temim',
    'mon3em': 'Monem',
    'ryadh':'Riadh',
    'sla7':'Slah',
    '3assoul':'Assoul',
    'na3im':'Naim',
    'fawzi':'Faouzi'
  };

  /// Retourne le nom canonique d'un joueur (alias résolu, sinon le nom brut).
  String canonicalName(String raw) {
    final key = raw.trim().toLowerCase();
    return _playerAliases[key] ?? raw.trim();
  }

  List<Player> _allPlayers = [];
  Map<String, int> _matchNa7laScores = {};
  Map<String, int> _matchBlueScores = {};

  String _searchQuery = '';
  SortOption _currentSort = SortOption.nameAsc;
  bool _isLoading = true;

  PlayerProvider() {
    _listenToPlayers();
    _listenToMatches();
  }

  // Getters
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  SortOption get currentSort => _currentSort;

  /// Liste dédoublonnée par identité canonique : les documents porteurs
  /// d'un alias sont fusionnés dans le joueur canonique (premier document
  /// conservé, renommé au nom canonique), avec les scores calculés
  /// dynamiquement depuis les matchs enregistrés.
  List<Player> get allPlayers {
    final seen = <String>{};
    final result = <Player>[];

    for (final player in _allPlayers) {
      final canonical = canonicalName(player.name);
      final key = canonical.toLowerCase();
      if (!seen.add(key)) continue;

      final named = canonical == player.name
          ? player
          : player.copyWith(name: canonical);

      final nScore = _matchNa7laScores[canonical] ?? named.na7laScore;
      final bScore = _matchBlueScores[canonical] ?? named.blueScore;

      result.add(named.copyWith(na7laScore: nScore, blueScore: bScore));
    }

    return result;
  }

  /// Retourne la liste filtrée et triée prête pour l'affichage UI
  List<Player> get filteredAndSortedPlayers {
    final computedPlayers = allPlayers;

    // 1. Filtrage par recherche
    List<Player> result = computedPlayers.where((player) {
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

  /// Écoute en temps réel les joueurs depuis Cloud Firestore
  void _listenToPlayers() {
    _playersSubscription = _firestoreService.getPlayersStream().listen(
          (playersList) {
        _allPlayers = playersList;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Erreur flux Firestore (Players) : $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Écoute en temps réel les matchs pour calculer automatiquement les scores
  /// des joueurs. Les noms des compositions sont résolus via les alias afin
  /// qu'un même joueur soit compté sous son nom canonique.
  void _listenToMatches() {
    _matchesSubscription = FirebaseFirestore.instance.collection('matches').snapshots().listen(
          (snapshot) {
        final Map<String, int> tempNa7la = {};
        final Map<String, int> tempBlue = {};

        for (var doc in snapshot.docs) {
          final data = doc.data();
          final na7laList = List<String>.from(data['na7laPlayers'] ?? []);
          final blueList = List<String>.from(data['bluePlayers'] ?? []);

          for (var name in na7laList) {
            final canonical = canonicalName(name);
            tempNa7la[canonical] = (tempNa7la[canonical] ?? 0) + 1;
          }
          for (var name in blueList) {
            final canonical = canonicalName(name);
            tempBlue[canonical] = (tempBlue[canonical] ?? 0) + 1;
          }
        }

        _matchNa7laScores = tempNa7la;
        _matchBlueScores = tempBlue;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Erreur flux Firestore (Matches) : $error');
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
    _matchesSubscription?.cancel();
    super.dispose();
  }
}