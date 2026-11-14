import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_navigation.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/sport_background.dart';

/// Page d'accueil « الاستقبال » : logo + 4 boutons d'accès rapide.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final logoSize = (height * 0.22).clamp(110.0, 190.0).toDouble();

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      appBar: AppBar(
        backgroundColor: AppColors.navyDark,
        shape: const Border(), // pas de filet or sur l'accueil
        leading: const AppMenuButton(),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: SportBackground()),
          SafeArea(
            top: false,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppLogo(size: logoSize),
                      const SizedBox(height: 16),
                      const AppWordmark(fontSize: 30),
                      const SizedBox(height: 4),
                      const SizedBox(height: 28),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 1.15,
                        children: const [
                          _HomeTile(
                            title: 'المباريات',
                            subtitle: 'Matches',
                            icon: Icons.sports_soccer,
                            colors: [Color(0xFF3B82F6), Color(0xFF1E3A8A)],
                            page: AppNavigation.results,
                          ),
                          _HomeTile(
                            title: 'الاخبار',
                            subtitle: 'Actualités',
                            icon: Icons.newspaper_sharp,
                            colors: [Color(0xFF8B5CF6), Color(0xFF4C1D95)],
                            page: AppNavigation.news,
                          ),
                          _HomeTile(
                            title: 'الاحصائيات',
                            subtitle: 'Statistiques',
                            icon: Icons.bar_chart_rounded,
                            colors: [Color(0xFF22C55E), Color(0xFF166534)],
                            page: AppNavigation.stats,
                          ),
                          _HomeTile(
                            title: 'مباراة اليوم',
                            subtitle: 'Match du jour',
                            icon: Icons.timer_sharp,
                            colors: [Color(0xFFFACC15), Color(0xFFA16207)],
                            page: AppNavigation.teams,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton carré glossy : dégradé, reflet, grande icône en filigrane.
class _HomeTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final int page;

  const _HomeTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    const radius = 22.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
            ),
            // Reflet glossy
            Positioned.fill(
              child: IgnorePointer(
                child: FractionallySizedBox(
                  alignment: Alignment.topCenter,
                  heightFactor: 0.45,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.28),
                          Colors.white.withValues(alpha: 0.02),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Icône décorative en filigrane
            Positioned(
              left: -12,
              bottom: -14,
              child: Icon(icon, size: 100, color: Colors.white.withValues(alpha: 0.12)),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                splashColor: Colors.white24,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  AppNavigation.tabIndex.value = page;
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.22),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                        ),
                        child: Icon(icon, color: Colors.white, size: 24),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
