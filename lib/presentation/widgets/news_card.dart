import 'dart:io';
import 'package:flutter/material.dart';
import '../../data/models/news_model.dart';
import '../../core/constants/app_colors.dart';

class NewsCard extends StatelessWidget {
  final NewsItem news;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCommentTap;

  const NewsCard({
    super.key,
    required this.news,
    required this.onEdit,
    required this.onDelete,
    required this.onCommentTap,
  });

  @override
  Widget build(BuildContext context) {
    // Gestion robuste de l'image (URL distante ou fichier local)
    Widget imageWidget;
    if (news.imageUrl.startsWith('http://') || news.imageUrl.startsWith('https://')) {
      imageWidget = Image.network(
        news.imageUrl,
        height: 190,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          height: 190,
          color: Colors.grey.shade200,
          child: const Center(
            child: Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
          ),
        ),
      );
    } else {
      imageWidget = Image.file(
        File(news.imageUrl),
        height: 190,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          height: 190,
          color: Colors.grey.shade200,
          child: const Center(
            child: Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
          ),
        ),
      );
    }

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
            // Section Image et Actions (Modifier / Supprimer / Date)
            Stack(
              children: [
                imageWidget,
                // Badge de la date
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                // Boutons Modifier / Supprimer
                Positioned(
                  top: 12,
                  left: 12,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white.withValues(alpha: 0.9),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.edit, size: 14, color: AppColors.primaryHeader),
                          onPressed: onEdit,
                          tooltip: 'تعديل',
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white.withValues(alpha: 0.9),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.delete, size: 14, color: Colors.redAccent),
                          onPressed: onDelete,
                          tooltip: 'حذف',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Section Texte (Titre, Description et Commentaires)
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
                  // Bouton d'accès aux commentaires
                  InkWell(
                    onTap: onCommentTap,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.comment_outlined, size: 18, color: AppColors.primaryHeader),
                            const SizedBox(width: 10),
                            Text(
                              'التعليقات (${news.comments.length})',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: AppColors.primaryHeader,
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
  }
}