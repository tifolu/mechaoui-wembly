import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/news_model.dart';

class NewsProvider extends ChangeNotifier {
  final CollectionReference _newsCollection =
  FirebaseFirestore.instance.collection('news');

  List<NewsItem> _items = [];
  bool _isLoading = false;
  bool _hasError = false;

  List<NewsItem> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  NewsProvider() {
    fetchNews();
  }

  Future<void> fetchNews() async {
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final snapshot = await _newsCollection.orderBy('createdAt', descending: true).get();
      _items = snapshot.docs.map((doc) => NewsItem.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint('Erreur lors du chargement des actualités : $e');
      _hasError = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addNews({required String title, required String description, required String imageUrl}) async {
    try {
      await _newsCollection.add({
        'title': title,
        'description': description,
        'date': 'نوفمبر 2026',
        'imageUrl': imageUrl,
        'comments': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      await fetchNews();
    } catch (e) {
      debugPrint('Erreur lors de l\'ajout : $e');
    }
  }

  Future<void> updateNews(String id, {required String title, required String description, required String imageUrl}) async {
    try {
      await _newsCollection.doc(id).update({
        'title': title,
        'description': description,
        'imageUrl': imageUrl,
      });
      await fetchNews();
    } catch (e) {
      debugPrint('Erreur lors de la modification : $e');
    }
  }

  Future<void> deleteNews(String id) async {
    try {
      await _newsCollection.doc(id).delete();
      await fetchNews();
    } catch (e) {
      debugPrint('Erreur lors de la suppression : $e');
    }
  }
}