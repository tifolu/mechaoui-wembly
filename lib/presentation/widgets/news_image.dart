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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sports_soccer,
                  size: 30, color: Colors.white.withValues(alpha: 0.45)),
              const SizedBox(height: 10),
              SizedBox(
                width: 90,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  value: total != null
                      ? progress.cumulativeBytesLoaded / total
                      : null,
                ),
              ),
            ],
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
          colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
        ),
      ),
      child: Center(
        child: child ??
            Icon(Icons.sports_soccer,
                size: 44, color: Colors.white.withValues(alpha: 0.4)),
      ),
    );
  }
}