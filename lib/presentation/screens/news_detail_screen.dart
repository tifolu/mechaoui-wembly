import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/news_model.dart';
import '../../providers/news_provider.dart';
import '../widgets/news_form_sheet.dart';
import '../widgets/news_image.dart';

/// Détail d'une actualité : grande image, titre, description complète.
class NewsDetailScreen extends StatelessWidget {
  final NewsItem item;

  const NewsDetailScreen({super.key, required this.item});

  Future<void> _confirmDelete(
      BuildContext context, NewsProvider provider, NewsItem current) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الخبر ؟'),
        content: Text('هل تريد حذف "${current.title}" نهائيا ؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      provider.deleteNews(current.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  Widget _roundAction(IconData icon, String tooltip, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: Colors.black38,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NewsProvider>();
    // Version la plus récente (si l'actualité vient d'être modifiée)
    final current = provider.items.firstWhere((n) => n.id == item.id, orElse: () => item);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            leading: const Padding(
              padding: EdgeInsets.all(6),
              child: BackButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(Colors.black38),
                  foregroundColor: WidgetStatePropertyAll(Colors.white),
                ),
              ),
            ),
            actions: [
              _roundAction(Icons.edit_rounded, 'تعديل',
                  () => showNewsForm(context, item: current)),
              _roundAction(Icons.delete_outline_rounded, 'حذف',
                  () => _confirmDelete(context, provider, current)),
              const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  NewsImage(url: current.imageUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66071433), Color(0x00071433), Color(0xB3071433)],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (current.dateLabel.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 14, color: AppColors.na7laDarkText),
                          const SizedBox(width: 6),
                          Text(
                            current.dateLabel,
                            style: const TextStyle(
                              color: AppColors.na7laDarkText,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Text(
                    current.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.navy,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: 64,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppColors.accentGold, AppColors.na7laPrimary]),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    current.description,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.8,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
