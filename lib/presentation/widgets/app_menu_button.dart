import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_navigation.dart';
import 'app_logo.dart';

/// Menu hamburger sportif (liste déroulante sombre) à placer dans `AppBar(leading: ...)`.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  static const List<({int page, String label, IconData icon})> _entries = [
    (page: AppNavigation.home, label: 'الاستقبال', icon: Icons.home_rounded),
    (page: AppNavigation.teams, label: 'الفرق', icon: Icons.groups_rounded),
    (page: AppNavigation.players, label: 'الملاعبية', icon: Icons.directions_run_rounded),
    (page: AppNavigation.results, label: 'النتائج', icon: Icons.emoji_events_rounded),
    (page: AppNavigation.stats, label: 'التحليل', icon: Icons.insights_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppNavigation.tabIndex,
      builder: (context, current, _) => PopupMenuButton<int>(
        tooltip: 'قائمة الإختيارات',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: AppColors.navy,
        elevation: 16,
        shadowColor: Colors.black,
        menuPadding: const EdgeInsets.all(6),
        constraints: const BoxConstraints(minWidth: 240),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        onSelected: (page) {
          HapticFeedback.selectionClick();
          AppNavigation.tabIndex.value = page;
        },
        // Bouton hamburger : carré arrondi translucide
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: const Center(child: Icon(Icons.menu_rounded, color: Colors.white)),
        ),
        itemBuilder: (_) => [
          // En-tête : logo + nom
          PopupMenuItem<int>(
            enabled: false,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  AppLogo(size: 38, glow: false),
                  SizedBox(width: 12),
                  AppWordmark(fontSize: 17),
                ],
              ),
            ),
          ),
          for (final e in _entries)
            PopupMenuItem<int>(
              value: e.page,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: _MenuTile(
                icon: e.icon,
                label: e.label,
                selected: e.page == current,
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;

  const _MenuTile({required this.icon, required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.navyDark : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(colors: [AppColors.accentGold, AppColors.na7laPrimary])
            : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AppColors.navyDark.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.1),
            ),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          if (selected) Icon(Icons.sports_soccer, size: 18, color: fg),
        ],
      ),
    );
  }
}
