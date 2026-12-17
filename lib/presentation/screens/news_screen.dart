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
    author: map['author'] ?? '',
    text: map['text'] ?? '',
    time: map['time'] ?? 'الآن',
  );
}

class NewsItem {
  final String id;
  final String title;
  final String description;
  final String date;
  final String author;
  final String imageUrl;
  final List<CommentItem> comments;

  NewsItem({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    required this.author,
    required this.imageUrl,
    required this.comments,
  });

  /// Format complet : date + heure (jj/mm/aaaa - hh:mm)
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
    final rawAuthor = (data['author'] as String?)?.trim() ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    // Date complète (date + heure) : champ 'date' sinon reconstruite depuis createdAt
    final resolvedDate = rawDate.isNotEmpty
        ? rawDate
        : (createdAt != null ? formatDateTime(createdAt) : '');

    return NewsItem(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      date: resolvedDate,
      author: rawAuthor,
      imageUrl: rawImage.startsWith('assets/')
          ? rawImage
          : 'assets/images/mechaoui-news.jpg',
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
  static const String _defaultNewsAsset = 'assets/images/mechaoui-news.jpg';
  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFB45309);
  static const Color _navy = Color(0xFF0F172A);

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

  /// Nom affiché : 1) nom du compte Google s'il existe,
  /// 2) sinon la partie de l'email avant le @.
  String _resolveAuthorName(User? user) {
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return email.isNotEmpty ? email : '';
  }

  // ------------------------------------------------------------------
  // Vignette image compacte (style icône)
  // ------------------------------------------------------------------
  Widget _buildNewsThumbnail(String imageSource) {
    final effectiveSource =
    imageSource.trim().startsWith('assets/') ? imageSource.trim() : _defaultNewsAsset;

    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.bluePrimary.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.bluePrimary.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.asset(
          effectiveSource,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, _, _) => Container(
            color: const Color(0xFFF1F5F9),
            child: const Center(
              child: Icon(Icons.newspaper_rounded,
                  size: 26, color: AppColors.bluePrimary),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Chip de date/heure complète (dorée) — jamais tronquée
  // ------------------------------------------------------------------
  Widget _buildDateChip(String date) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 11, color: _goldDark),
          const SizedBox(width: 4),
          Text(
            date,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _goldDark,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Pill de l'auteur (nom du compte Google ou de l'email)
  // ------------------------------------------------------------------
  Widget _buildAuthorPill(String author, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_rounded, size: 12, color: accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              author,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Petites bulles d'action (Modifier / Supprimer)
  // ------------------------------------------------------------------
  Widget _buildActionBubble({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.1),
        shape: CircleBorder(
          side: BorderSide(color: color.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Halo dot (point avec auréole)
  // ------------------------------------------------------------------
  Widget _buildHaloDot(Color color) {
    return Container(
      width: 16,
      height: 16,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Dialogue d'ajout / édition
  // ------------------------------------------------------------------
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
                  // En-tête sportif dégradé Na7la / Blue
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      gradient: LinearGradient(
                        colors: [
                          AppColors.na7laPrimary,
                          AppColors.primaryHeader,
                          AppColors.bluePrimary,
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
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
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
                              _buildNewsThumbnail(_defaultNewsAsset),
                              Positioned.directional(
                                textDirection: TextDirection.rtl,
                                bottom: 0,
                                start: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _gold.withValues(alpha: 0.92),
                                    borderRadius: const BorderRadius.only(
                                      bottomLeft: Radius.circular(13),
                                      topRight: Radius.circular(13),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.photo_rounded,
                                          color: Colors.white, size: 12),
                                      SizedBox(width: 4),
                                      Text(
                                        'صورة الخبر المعتمدة',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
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

                        // Boutons d'action (largeurs égales)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  foregroundColor: Colors.red.shade600,
                                  side: BorderSide(color: Colors.red.shade300),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isSaving ? null : () => Navigator.pop(dialogContext),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                label: const Text(
                                  'إلغاء',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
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
                                  final User? currentUser = _tryGetCurrentUser();
                                  final String authorName =
                                  _resolveAuthorName(currentUser);

                                  var saved = false;
                                  try {
                                    if (!isEditing) {
                                      await _newsCollection.add({
                                        'title': title,
                                        'description': description,
                                        'date': fullDateTime,
                                        'author': authorName,
                                        'authorUid': currentUser?.uid,
                                        'imageUrl': _defaultNewsAsset,
                                        'comments': [],
                                        'createdAt': Timestamp.fromDate(now),
                                      });
                                    } else {
                                      // L'auteur original est préservé lors de l'édition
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

  // ------------------------------------------------------------------
  // Confirmation de suppression — le dialogue se ferme AVANT le await,
  // puis la suppression est faite depuis le State (plus d'assertion
  // '_history.isNotEmpty' sur le Navigator).
  // ------------------------------------------------------------------
  Future<void> _confirmDelete(NewsItem news) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('فسخ الخبر'),
          content: const Text('تحب تفسخ الخبر ؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('بدلت رايي', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _newsCollection.doc(news.id).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الخبر بنجاح ✅')),
      );
    } catch (e) {
      debugPrint('Erreur lors de la suppression de l\'actualité : $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حذف الخبر، حاول مرة أخرى')),
      );
    }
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
            top: 12,
          ),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        _buildHaloDot(AppColors.na7laPrimary),
                        const SizedBox(width: 6),
                        _buildHaloDot(AppColors.bluePrimary),
                        const SizedBox(width: 10),
                        Text(
                          'التعليقات (${news.comments.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _navy,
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
                Divider(color: Colors.grey.shade200),
                Expanded(
                  child: news.comments.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sports_soccer_rounded,
                            size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        const Text(
                          'لا توجد تعليقات بعد، كن أول المعلقين!',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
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
                                Row(
                                  children: [
                                    _buildHaloDot(accent),
                                    const SizedBox(width: 6),
                                    Text(
                                      comment.author,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: accent,
                                      ),
                                    ),
                                  ],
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
                          fillColor: const Color(0xFFF8FAFC),
                          filled: true,
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.bluePrimary, width: 1.5),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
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

                        try {
                          await _newsCollection.doc(news.id).update({
                            'comments': updatedComments,
                          });
                        } catch (e) {
                          debugPrint('Erreur lors de l\'ajout du commentaire : $e');
                        }

                        commentController.clear();
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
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

  // ------------------------------------------------------------------
  // Carte d'actualité (style sport compact)
  // ------------------------------------------------------------------
  Widget _buildNewsCard(NewsItem news, Color primaryAccent) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryAccent.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppColors.na7laPrimary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(-3, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bandeau dégradé sportif (Na7la -> Blue)
            Container(
              height: 4,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- En-tête : vignette + (titre / date+heure+auteur) + actions ----
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildNewsThumbnail(news.imageUrl),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Ligne 1 : titre
                            Text(
                              news.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: _navy,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Ligne 2 : date/heure + nom de l'auteur
                            Row(
                              children: [
                                if (news.date.isNotEmpty) ...[
                                  Flexible(child: _buildDateChip(news.date)),
                                  const SizedBox(width: 6),
                                ],
                                if (news.author.isNotEmpty)
                                  Flexible(child: _buildAuthorPill(news.author, primaryAccent)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        children: [
                          _buildActionBubble(
                            icon: Icons.edit,
                            color: AppColors.primaryHeader,
                            tooltip: 'تعديل',
                            onTap: () => _showNewsDialog(newsToEdit: news),
                          ),
                          const SizedBox(height: 8),
                          _buildActionBubble(
                            icon: Icons.delete,
                            color: Colors.redAccent,
                            tooltip: 'حذف',
                            onTap: () => _confirmDelete(news),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ---- Description ----
                  Text(
                    news.description,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.grey.shade700,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: primaryAccent.withValues(alpha: 0.18)),
                  const SizedBox(height: 10),
                  // ---- Footer commentaires (pill + compteur) ----
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: primaryAccent.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openCommentsModal(news),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 9),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.comment_outlined,
                                    size: 17,
                                    color: primaryAccent,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'التعليقات',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: primaryAccent,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${news.comments.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => _openCommentsModal(news),
                        child: Text(
                          'إضافة تعليق...',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade500,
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
              return const Center(
                child: CircularProgressIndicator(color: AppColors.bluePrimary),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sports_soccer_rounded,
                        size: 48, color: Colors.grey.shade300),
                    const SizedBox(height: 10),
                    const Text(
                      'لا توجد أخبار حالياً. اضغط على زر الإضافة أدناه.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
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
                final primaryAccent =
                index.isEven ? AppColors.na7laPrimary : AppColors.bluePrimary;

                return _buildNewsCard(news, primaryAccent);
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