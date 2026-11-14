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

  Map<String, dynamic> toMap() => {
    'title': title,
    'time': time,
    'location': location,
    'na7laPlayers': na7laPlayers,
    'bluePlayers': bluePlayers,
    'na7laScore': na7laScore,
    'blueScore': blueScore,
    'isCompleted': isCompleted,
  };

  factory MatchModel.fromMap(String id, Map<String, dynamic> map) => MatchModel(
    id: id,
    title: map['title'] ?? '',
    time: map['time'] ?? '',
    location: map['location'] ?? 'Mechaoui Wembly Stadium',
    na7laPlayers: List<String>.from(map['na7laPlayers'] ?? []),
    bluePlayers: List<String>.from(map['bluePlayers'] ?? []),
    na7laScore: map['na7laScore'] ?? 0,
    blueScore: map['blueScore'] ?? 0,
    isCompleted: map['isCompleted'] ?? false,
    createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
  );
}
