import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Image d'actualité (lien web) avec chargement et repli aux couleurs de l'app.
class NewsImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;

  const NewsImage({super.key, required this.url, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) return _placeholder();

    return Image.network(
      url.trim(),
      width: width,
      height: height,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final total = progress.expectedTotalBytes;
        return _placeholder(
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.accentGold,
            value: total != null ? progress.cumulativeBytesLoaded / total : null,
          ),
        );
      },
      errorBuilder: (context, error, stack) => _placeholder(),
    );
  }

  Widget _placeholder({Widget? child}) {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyLight, AppColors.navyDark],
        ),
      ),
      child: Center(
        child: child ??
            Icon(Icons.sports_soccer, size: 44, color: Colors.white.withValues(alpha: 0.25)),
      ),
    );
  }
}
