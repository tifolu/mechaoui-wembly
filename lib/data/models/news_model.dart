import 'package:cloud_firestore/cloud_firestore.dart';

class CommentItem {
  final String author;
  final String text;
  final String time;

  CommentItem({required this.author, required this.text, required this.time});

  Map<String, dynamic> toMap() => {
    'author': author,
    'text': text,
    'time': time,
  };

  factory CommentItem.fromMap(Map<String, dynamic> map) => CommentItem(
    author: map['author'] ?? 'مشجع',
    text: map['text'] ?? '',
    time: map['time'] ?? 'الآن',
  );
}

class NewsItem {
  final String id;
  final String title;
  final String description;
  final String date;
  final String imageUrl;
  final List<CommentItem> comments;

  // Getter de compatibilité si du code appelle dateLabel
  String get dateLabel => date;

  NewsItem({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.imageUrl,
    required this.comments,
  });

  factory NewsItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawComments = data['comments'] as List<dynamic>? ?? [];

    List<CommentItem> parsedComments = rawComments.map((c) {
      return CommentItem.fromMap(Map<String, dynamic>.from(c as Map));
    }).toList();

    return NewsItem(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      date: data['date'] ?? 'اليوم',
      imageUrl: data['imageUrl'] ?? '',
      comments: parsedComments,
    );
  }
}