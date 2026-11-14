import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_navigation.dart';

/// Barre de navigation du bas : الاستقبال - التشكيلة - الاخبار - النتائج - الاحصائيات.
/// (aucun onglet n'est en surbrillance sur une page absente de la barre, ex. الملاعبية)
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key});

  static const List<({int page, IconData icon, String label})> _items = [
    (page: AppNavigation.home, icon: Icons.home_rounded, label: 'الاستقبال'),
    (page: AppNavigation.teams, icon: Icons.sports_soccer, label: 'التشكيلة'),
    (page: AppNavigation.news, icon: Icons.newspaper_rounded, label: 'الاخبار'),
    (page: AppNavigation.results, icon: Icons.emoji_events_rounded, label: 'النتائج'),
    (page: AppNavigation.stats, icon: Icons.bar_chart_rounded, label: 'الاحصائيات'),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppNavigation.tabIndex,
      builder: (context, current, _) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.navyDark],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(0)),
          boxShadow: [
            BoxShadow(color: Color(0x55000000), blurRadius: 16, offset: Offset(0, -4)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
              child: Row(
                children: [
                  for (final item in _items)
                    Expanded(
                      child: _BarItem(
                        icon: item.icon,
                        label: item.label,
                        selected: item.page == current,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          AppNavigation.tabIndex.value = item.page;
                        },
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
}

class _BarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inactive = Colors.white.withValues(alpha: 0.65);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        colors: [AppColors.accentGold, AppColors.na7laPrimary])
                    : null,
                borderRadius: BorderRadius.circular(16),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.accentGold.withValues(alpha: 0.4),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, size: 22, color: selected ? AppColors.navyDark : inactive),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? AppColors.accentGold : inactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
