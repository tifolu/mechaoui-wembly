import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/app_menu_button.dart';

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

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  /// Collection Firestore (null si Firebase n'est pas initialisé, ex. : tests de widgets)
  late final CollectionReference? _news = _tryGetNewsCollection();

  /// Flux unique : évite de se réabonner à chaque setState (plus de clignotement du chargement)
  late final Stream<QuerySnapshot>? _newsStream =
  _news?.orderBy('createdAt', descending: true).snapshots();

  CollectionReference get _newsCollection => _news!;

  static CollectionReference? _tryGetNewsCollection() {
    try {
      return FirebaseFirestore.instance.collection('news');
    } catch (_) {
      return null;
    }
  }

  bool _isUploading = false;

  /// Fonction pour uploader l'image vers Firebase Storage et récupérer son URL publique
  Future<String> _uploadImageToStorage(XFile imageFile, String existingUrl) async {
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('news_images/${DateTime.now().millisecondsSinceEpoch}_${imageFile.name}');

      if (kIsWeb) {
        // Pour le Web
        var bytes = await imageFile.readAsBytes();
        UploadTask uploadTask = storageRef.putData(bytes);
        TaskSnapshot snapshot = await uploadTask;
        return await snapshot.ref.getDownloadURL();
      } else {
        // Pour Mobile (Android / iOS)
        File file = File(imageFile.path);
        UploadTask uploadTask = storageRef.putFile(file);
        TaskSnapshot snapshot = await uploadTask;
        return await snapshot.ref.getDownloadURL();
      }
    } catch (e) {
      debugPrint('Erreur lors de l\'upload de l\'image : $e');
      return existingUrl; // Retourne l'ancienne URL en cas d'échec
    }
  }

  void _showNewsDialog({NewsItem? newsToEdit}) {
    final titleController = TextEditingController(text: newsToEdit?.title ?? '');
    final descController = TextEditingController(text: newsToEdit?.description ?? '');
    final imageController = TextEditingController(text: newsToEdit?.imageUrl ?? '');

    XFile? pickedImageFile;
    final ImagePicker picker = ImagePicker();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              newsToEdit == null ? 'إضافة خبر جديد' : 'تعديل الخبر',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'عنوان الخبر',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'تفاصيل الخبر',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Gestion de l'image (URL ou Fichier local avec upload Storage)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: imageController,
                          decoration: InputDecoration(
                            labelText: 'رابط الصورة (URL)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            isDense: true,
                          ),
                          onChanged: (_) => setDialogState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppColors.primaryHeader),
                        icon: const Icon(Icons.upload_file),
                        tooltip: 'اختر ملف من الجهاز',
                        onPressed: () async {
                          final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                          if (image != null) {
                            setDialogState(() {
                              pickedImageFile = image;
                              imageController.text = image.name;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  if (pickedImageFile != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'تم اختيار الصورة: ${pickedImageFile!.name}',
                      style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primaryHeader),
                onPressed: _isUploading
                    ? null
                    : () async {
                  if (titleController.text.trim().isEmpty) return;

                  setDialogState(() => _isUploading = true);
                  setState(() => _isUploading = true);

                  final title = titleController.text.trim();
                  final description = descController.text.trim();

                  var saved = false;
                  try {
                    String finalImageUrl = imageController.text.trim();

                    // Si un nouveau fichier local a été choisi, on l'uploade sur Firebase Storage
                    if (pickedImageFile != null) {
                      finalImageUrl = await _uploadImageToStorage(
                        pickedImageFile!,
                        newsToEdit?.imageUrl ?? '',
                      );
                    } else if (finalImageUrl.isEmpty) {
                      finalImageUrl = newsToEdit?.imageUrl ??
                          'https://images.unsplash.com/photo-1574629810360-7efbbe195018?auto=format&fit=crop&w=800&q=80';
                    }

                    if (newsToEdit == null) {
                      await _newsCollection.add({
                        'title': title,
                        'description': description,
                        'date': 'نوفمبر 2026',
                        'imageUrl': finalImageUrl,
                        'comments': [],
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                    } else {
                      await _newsCollection.doc(newsToEdit.id).update({
                        'title': title,
                        'description': description,
                        'imageUrl': finalImageUrl,
                      });
                    }
                    saved = true;
                  } catch (e) {
                    debugPrint('Erreur lors de l\'enregistrement de l\'actualité : $e');
                  }

                  // Toujours remettre le bouton en état normal (même en cas d'erreur)
                  if (mounted) setState(() => _isUploading = false);

                  // `dialogContext.mounted` : vérifie le contexte du dialogue (et non celui de l'écran)
                  if (!dialogContext.mounted) return;
                  if (saved) {
                    Navigator.pop(dialogContext);
                  } else {
                    setDialogState(() {});
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(content: Text('تعذر حفظ الخبر، حاول مرة أخرى')),
                    );
                  }
                },
                child: _isUploading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
                    : Text(newsToEdit == null ? 'إضافة' : 'حفظ التعديلات'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(NewsItem news) {
    showDialog(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('حذف الخبر'),
          content: const Text('هل أنت متأكد من رغبتك في حذف هذا الخبر؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                await _newsCollection.doc(news.id).delete();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCommentsModal(NewsItem news) {
    final commentController = TextEditingController();
    final authorController = TextEditingController(text: 'مشجع');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 20,
          ),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'التعليقات (${news.comments.length})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: news.comments.isEmpty
                      ? const Center(
                    child: Text('لا توجد تعليقات بعد، كن أول المعلقين!', style: TextStyle(color: Colors.grey)),
                  )
                      : ListView.builder(
                    itemCount: news.comments.length,
                    itemBuilder: (context, index) {
                      final comment = news.comments[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  comment.author,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E40AF)),
                                ),
                                Text(
                                  comment.time,
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              comment.text,
                              style: const TextStyle(fontSize: 13, color: Colors.black87),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        decoration: InputDecoration(
                          hintText: 'اكتب تعليقاً...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryHeader,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send, size: 18),
                      onPressed: () async {
                        if (commentController.text.trim().isEmpty) return;

                        final newComment = CommentItem(
                          author: authorController.text.trim().isNotEmpty ? authorController.text.trim() : 'مشجع',
                          text: commentController.text.trim(),
                          time: 'الآن',
                        );

                        final updatedComments = news.comments.map((c) => c.toMap()).toList()
                          ..add(newComment.toMap());

                        await _newsCollection.doc(news.id).update({
                          'comments': updatedComments,
                        });

                        commentController.clear();
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          leading: const AppMenuButton(),
          title: const Text(
            'أخبار الفريقين',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          backgroundColor: AppColors.primaryHeader,
          elevation: 0,
        ),
        body: _newsStream == null
            ? const Center(
          child: Text('تعذر الاتصال بقاعدة البيانات', style: TextStyle(color: Colors.grey)),
        )
            : StreamBuilder<QuerySnapshot>(
          stream: _newsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Text('لا توجد أخبار حالياً. اضغط على زر الإضافة أدناه.', style: TextStyle(color: Colors.grey)),
              );
            }

            final newsList = snapshot.data!.docs
                .map((doc) => NewsItem.fromFirestore(doc))
                .toList();

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: newsList.length,
              itemBuilder: (context, index) {
                final news = newsList[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            Image.network(
                              news.imageUrl,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                height: 180,
                                color: Colors.grey.shade200,
                                child: const Center(
                                  child: Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  news.date,
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.white.withValues(alpha: 0.9),
                                    child: IconButton(
                                      icon: const Icon(Icons.edit, size: 14, color: Color(0xFF1E40AF)),
                                      onPressed: () => _showNewsDialog(newsToEdit: news),
                                      tooltip: 'تعديل',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.white.withValues(alpha: 0.9),
                                    child: IconButton(
                                      icon: const Icon(Icons.delete, size: 14, color: Colors.redAccent),
                                      onPressed: () => _confirmDelete(news),
                                      tooltip: 'حذف',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                news.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                news.description,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.grey.shade700,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _openCommentsModal(news),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.comment_outlined, size: 18, color: Color(0xFF1E40AF)),
                                        const SizedBox(width: 10),
                                        Text(
                                          'التعليقات (${news.comments.length})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                            color: Color(0xFF1E40AF),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Text(
                                      'إضافة تعليق...',
                                      style: TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showNewsDialog(),
          backgroundColor: AppColors.primaryHeader,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('إضافة خبر', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}