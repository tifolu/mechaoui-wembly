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

  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFB45309);
  static const Color _navy = Color(0xFF0F172A);

  // ------------------------------------------------------------------
  // Vignette image compacte (style icône)
  // ------------------------------------------------------------------
  Widget _buildImageFallback() {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: const Center(
        child: Icon(
          Icons.sports_soccer_rounded,
          size: 26,
          color: AppColors.bluePrimary,
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    final String url = news.imageUrl.trim();
    final bool isNetwork =
        url.startsWith('http://') || url.startsWith('https://');
    final bool hasImage = url.isNotEmpty;

    Widget content = _buildImageFallback();
    if (hasImage) {
      content = isNetwork
          ? Image.network(
        url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildImageFallback(),
      )
          : Image.file(
        File(url),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildImageFallback(),
      );
    }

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
        child: content,
      ),
    );
  }

  // ------------------------------------------------------------------
  // Halo dot (point avec auréole) — même style que le carousel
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
  // Chip de date dorée
  // ------------------------------------------------------------------
  Widget _buildDateChip() {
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
            news.date,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: _goldDark,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Footer commentaires (pill + compteur)
  // ------------------------------------------------------------------
  Widget _buildCommentsFooter() {
    final int count = news.comments.length;

    return Row(
      children: [
        Expanded(
          child: Material(
            color: AppColors.bluePrimary.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onCommentTap,
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    const Icon(
                      Icons.comment_outlined,
                      size: 17,
                      color: AppColors.bluePrimary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'التعليقات',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.bluePrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.bluePrimary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$count',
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
          onTap: onCommentTap,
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
    );
  }

  // ------------------------------------------------------------------
  // Build
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.bluePrimary.withValues(alpha: 0.10),
          width: 1,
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
                  // ---- En-tête : vignette + titre/date + actions ----
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildThumbnail(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildHaloDot(AppColors.na7laPrimary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    news.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.bold,
                                      color: _navy,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _buildDateChip(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        children: [
                          Tooltip(
                            message: 'تعديل',
                            child: Material(
                              color: AppColors.primaryHeader
                                  .withValues(alpha: 0.1),
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: AppColors.primaryHeader
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: onEdit,
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.edit,
                                    size: 15,
                                    color: AppColors.primaryHeader,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Tooltip(
                            message: 'حذف',
                            child: Material(
                              color: Colors.red.withValues(alpha: 0.1),
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: Colors.red.withValues(alpha: 0.25),
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: onDelete,
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.delete,
                                    size: 15,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ),
                            ),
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
                  Divider(height: 1, color: Colors.grey.shade200),
                  const SizedBox(height: 10),
                  // ---- Footer commentaires ----
                  _buildCommentsFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}