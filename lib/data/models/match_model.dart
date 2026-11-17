import 'package:cloud_firestore/cloud_firestore.dart';

class MatchModel {
  final String id;
  final String title; // Ex: "Match #24 - Semaine 4"
  final String time; // Ex: "20:00"
  final String location; // Ex: "Mechaoui Wembly Stadium"
  final List<String> na7laPlayers;
  final List<String> bluePlayers;
  int na7laScore;
  int blueScore;
  bool isCompleted;
  final DateTime? createdAt; // date d'enregistrement (Firestore)

  MatchModel({
    required this.id,
    required this.title,
    required this.time,
    this.location = "Mechaoui Wembly Stadium",
    required this.na7laPlayers,
    required this.bluePlayers,
    this.na7laScore = 0,
    this.blueScore = 0,
    this.isCompleted = false,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final String winner = na7laScore > blueScore
        ? 'na7la'
        : (blueScore > na7laScore ? 'blue' : 'draw');

    return {
      'title': title,
      'time': time,
      'location': location,
      'na7laPlayers': na7laPlayers,
      'bluePlayers': bluePlayers,
      'na7laScore': na7laScore,
      'blueScore': blueScore,
      'teamAWinner': winner,
      'isCompleted': isCompleted,
    };
  }

  factory MatchModel.fromMap(String id, Map<String, dynamic> map) {
    final int sNa7la = (map['na7laScore'] ?? map['scoreNa7la'] ?? 0) as int;
    final int sBlue = (map['blueScore'] ?? map['scoreBlue'] ?? 0) as int;

    return MatchModel(
      id: id,
      title: map['title'] ?? 'مقابلة ودية',
      time: map['time'] ?? '',
      location: map['location'] ?? 'Mechaoui Wembly Stadium',
      na7laPlayers: List<String>.from(map['na7laPlayers'] ?? []),
      bluePlayers: List<String>.from(map['bluePlayers'] ?? []),
      na7laScore: sNa7la,
      blueScore: sBlue,
      // Si isCompleted n'est pas défini sur un ancien document, on le considère complété par défaut
      isCompleted: map['isCompleted'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}