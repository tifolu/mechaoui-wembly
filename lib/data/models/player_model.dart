import 'package:cloud_firestore/cloud_firestore.dart';

class Player {
  final String id;
  String name;
  String position; // poste de jeu ('' = non défini)
  int na7laScore;
  int blueScore;
  int won;
  int lost;
  int draws;

  Player({
    required this.id,
    required this.name,
    this.position = '',
    this.na7laScore = 0,
    this.blueScore = 0,
    this.won = 0,
    this.lost = 0,
    this.draws = 0,
  });

  int get totalMatches => na7laScore + blueScore;

  /// Pourcentage de matchs joués avec la Na7la Team (0 si aucun match)
  double get na7laPercent => totalMatches == 0 ? 0 : na7laScore * 100 / totalMatches;

  /// Pourcentage de matchs joués avec la Blue Team (0 si aucun match)
  double get bluePercent => totalMatches == 0 ? 0 : blueScore * 100 / totalMatches;

  /// Méthode copyWith pour cloner et modifier facilement l'objet
  Player copyWith({
    String? id,
    String? name,
    String? position,
    int? na7laScore,
    int? blueScore,
    int? won,
    int? lost,
    int? draws,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      position: position ?? this.position,
      na7laScore: na7laScore ?? this.na7laScore,
      blueScore: blueScore ?? this.blueScore,
      won: won ?? this.won,
      lost: lost ?? this.lost,
      draws: draws ?? this.draws,
    );
  }

  // Conversion vers Map pour envoi à Firestore
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'position': position,
      'na7laScore': na7laScore,
      'blueScore': blueScore,
      'won': won,
      'lost': lost,
      'draws': draws,
    };
  }

  // Création d'un objet Player depuis un document Firestore
  factory Player.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Player(
      id: doc.id,
      name: data['name'] ?? '',
      position: data['position'] ?? '',
      na7laScore: data['na7laScore'] ?? 0,
      blueScore: data['blueScore'] ?? 0,
      won: data['won'] ?? 0,
      lost: data['lost'] ?? 0,
      draws: data['draws'] ?? 0,
    );
  }
}