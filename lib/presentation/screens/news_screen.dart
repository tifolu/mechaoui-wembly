import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  static String formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year - $hour:$minute';
  }

  factory NewsItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawComments = data['comments'] as List<dynamic>? ?? [];

    List<CommentItem> parsedComments = rawComments.map((c) {
      return CommentItem.fromMap(Map<String, dynamic>.from(c as Map));
    }).toList();

    final rawImage = (data['imageUrl'] as String?)?.trim() ?? '';
    final rawDate = (data['date'] as String?)?.trim() ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    final resolvedDate = rawDate.isNotEmpty
        ? rawDate
        : (createdAt != null ? formatDateTime(createdAt) : formatDateTime(DateTime.now()));

    return NewsItem(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      date: resolvedDate,
      imageUrl: rawImage.startsWith('assets/')
          ? rawImage
          : 'assets/images/mechaoui-news.jpeg',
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
  static const String _defaultNewsAsset = 'assets/images/mechaoui-news.jpeg';
  static const double _newsImageHeight = 132.0;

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

  bool _isSaving = false;

  User? _tryGetCurrentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// Priorité au displayName, sinon la partie de l'email avant @,
  /// sinon le nom générique.
  String _resolveAuthorName(User? user) {
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'مشجع';
  }

  Widget _buildNewsImage(String imageSource, {double height = _newsImageHeight}) {
    final effectiveSource =
    imageSource.trim().startsWith('assets/') ? imageSource.trim() : _defaultNewsAsset;

    return Image.asset(
      effectiveSource,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.na7laPrimary.withValues(alpha: 0.16),
              AppColors.bluePrimary.withValues(alpha: 0.16),
            ],
          ),
        ),
        child: const Center(
          child: Icon(Icons.newspaper_rounded, size: 34, color: Colors.grey),
        ),
      ),
    );
  }

  void _showNewsDialog({NewsItem? newsToEdit}) {
    final titleController = TextEditingController(text: newsToEdit?.title ?? '');
    final descController = TextEditingController(text: newsToEdit?.description ?? '');
    final bool isEditing = newsToEdit != null;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // En-tête moderne dégradé Na7la / Blue
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      gradient: LinearGradient(
                        colors: [
                          AppColors.bluePrimary,
                          AppColors.primaryHeader,
                          AppColors.na7laPrimary,
                        ],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isEditing ? Icons.edit_note_rounded : Icons.campaign_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'تعديل الخبر' : 'إضافة خبر جديد',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              Text(
                                'نشرة الذباب والنحلة الرسمية',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Aperçu discret de l'image fixe de news
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              _buildNewsImage(_defaultNewsAsset, height: 105),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.photo_rounded, color: Colors.white, size: 13),
                                      SizedBox(width: 5),
                                      Text(
                                        'صورة الخبر المعتمدة',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Champ titre
                        TextField(
                          controller: titleController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'عنوان الخبر',
                            prefixIcon: const Icon(
                              Icons.title_rounded,
                              color: AppColors.bluePrimary,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.bluePrimary,
                                width: 1.8,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.bluePrimary.withValues(alpha: 0.22),
                              ),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Champ description
                        TextField(
                          controller: descController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: 'تفاصيل الخبر',
                            alignLabelWithHint: true,
                            prefixIcon: const Padding(
                              padding: EdgeInsets.only(bottom: 54),
                              child: Icon(
                                Icons.article_outlined,
                                color: AppColors.na7laPrimary,
                                size: 20,
                              ),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.na7laPrimary,
                                width: 1.8,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.na7laPrimary.withValues(alpha: 0.22),
                              ),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Boutons d'action
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  foregroundColor: Colors.grey.shade700,
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isSaving ? null : () => Navigator.pop(dialogContext),
                                child: const Text(
                                  'إلغاء',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  backgroundColor: AppColors.na7laPrimary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () async {
                                  if (titleController.text.trim().isEmpty) return;

                                  setDialogState(() => _isSaving = true);
                                  setState(() => _isSaving = true);

                                  final title = titleController.text.trim();
                                  final description = descController.text.trim();
                                  final now = DateTime.now();
                                  final fullDateTime = NewsItem.formatDateTime(now);

                                  var saved = false;
                                  try {
                                    if (!isEditing) {
                                      await _newsCollection.add({
                                        'title': title,
                                        'description': description,
                                        'date': fullDateTime,
                                        'imageUrl': _defaultNewsAsset,
                                        'comments': [],
                                        'createdAt': Timestamp.fromDate(now),
                                      });
                                    } else {
                                      await _newsCollection.doc(newsToEdit.id).update({
                                        'title': title,
                                        'description': description,
                                        'imageUrl': _defaultNewsAsset,
                                      });
                                    }
                                    saved = true;
                                  } catch (e) {
                                    debugPrint(
                                      'Erreur lors de l\'enregistrement de l\'actualité : $e',
                                    );
                                  }

                                  if (mounted) setState(() => _isSaving = false);

                                  if (!dialogContext.mounted) return;
                                  if (saved) {
                                    Navigator.pop(dialogContext);
                                  } else {
                                    setDialogState(() {});
                                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                                      const SnackBar(
                                        content: Text('تعذر حفظ الخبر، حاول مرة أخرى'),
                                      ),
                                    );
                                  }
                                },
                                child: _isSaving
                                    ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                                    : Text(
                                  isEditing ? 'حفظ التعديلات' : 'نشر الخبر',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
          title: const Text('فسخ الخبر'),
          content: const Text('تحب تفسخ الخبر ؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('بدلت رايي', style: TextStyle(color: Colors.grey)),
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

    final User? currentUser = _tryGetCurrentUser();
    final String authorName = _resolveAuthorName(currentUser);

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
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.na7laPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.bluePrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'التعليقات (${news.comments.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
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
                    child: Text(
                      'لا توجد تعليقات بعد، كن أول المعلقين!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                      : ListView.builder(
                    itemCount: news.comments.length,
                    itemBuilder: (context, index) {
                      final comment = news.comments[index];
                      final accent = index.isEven
                          ? AppColors.na7laPrimary
                          : AppColors.bluePrimary;
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: accent.withValues(alpha: 0.22)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  comment.author,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: accent,
                                  ),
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
                          hintText: 'خليلنا تعليق...',
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.bluePrimary, width: 1.5),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.bluePrimary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send, size: 18),
                      onPressed: () async {
                        if (commentController.text.trim().isEmpty) return;

                        final newComment = CommentItem(
                          author: authorName,
                          text: commentController.text.trim(),
                          time: NewsItem.formatDateTime(DateTime.now()),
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
            'آخر أخبار الذباب و النحلة',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.bluePrimary,
                  AppColors.primaryHeader,
                  AppColors.na7laPrimary,
                ],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
            ),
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
                child: Text(
                  'لا توجد أخبار حالياً. اضغط على زر الإضافة أدناه.',
                  style: TextStyle(color: Colors.grey),
                ),
              );
            }

            final newsList = snapshot.data!.docs
                .map((doc) => NewsItem.fromFirestore(doc))
                .toList();

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: newsList.length,
              itemBuilder: (context, index) {
                final news = newsList[index];
                final isEvenCard = index.isEven;
                final primaryAccent =
                isEvenCard ? AppColors.na7laPrimary : AppColors.bluePrimary;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: primaryAccent.withValues(alpha: 0.25),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.bluePrimary.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bandeau bicolore Na7la / Blue en haut de chaque carte
                      Container(
                        height: 4,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          gradient: LinearGradient(
                            colors: [
                              AppColors.na7laPrimary,
                              AppColors.bluePrimary,
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              _buildNewsImage(news.imageUrl, height: _newsImageHeight),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.24),
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.16),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryAccent.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    news.date,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundColor: Colors.white.withValues(alpha: 0.94),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        icon: const Icon(
                                          Icons.edit,
                                          size: 14,
                                          color: AppColors.bluePrimary,
                                        ),
                                        onPressed: () => _showNewsDialog(newsToEdit: news),
                                        tooltip: 'تعديل',
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundColor: Colors.white.withValues(alpha: 0.94),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        icon: const Icon(
                                          Icons.delete,
                                          size: 14,
                                          color: Colors.redAccent,
                                        ),
                                        onPressed: () => _confirmDelete(news),
                                        tooltip: 'حذف',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 4,
                                  height: 20,
                                  margin: const EdgeInsets.only(top: 2, left: 8),
                                  decoration: BoxDecoration(
                                    color: primaryAccent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    news.title,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              news.description,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Colors.grey.shade700,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Divider(
                              height: 1,
                              color: primaryAccent.withValues(alpha: 0.18),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () => _openCommentsModal(news),
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.comment_outlined,
                                          size: 18,
                                          color: primaryAccent,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'التعليقات (${news.comments.length})',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                            color: primaryAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primaryAccent.withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'إضافة تعليق...',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: primaryAccent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showNewsDialog(),
          backgroundColor: AppColors.na7laPrimary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'إضافة خبر',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}