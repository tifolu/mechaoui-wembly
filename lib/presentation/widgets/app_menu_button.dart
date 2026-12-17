import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/services/update_checker.dart';

import 'about_app_sheet.dart';
import 'app_logo.dart';
import '../../providers/auth_provider.dart';
/// Menu hamburger sportif (liste déroulante sombre) à placer dans `AppBars(leading:...)`.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  static const List<({int page, String label, IconData icon})> _entries = [
    (page: AppNavigation.home, label: 'الاستقبال', icon: Icons.home_rounded),
    (page: AppNavigation.teams, label: 'التشكيلية', icon: Icons.groups_rounded),
    (page: AppNavigation.players, label: 'الملاعبية', icon: Icons.directions_run_rounded),
    (page: AppNavigation.results, label: 'النتائج', icon: Icons.emoji_events_rounded),
    (page: AppNavigation.stats, label: 'الإحصائيات', icon: Icons.insights_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return ValueListenableBuilder<int>(
      valueListenable: AppNavigation.tabIndex,
      builder: (context, current, _) => PopupMenuButton<dynamic>(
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
        onSelected: (value) {
          HapticFeedback.selectionClick();
          if (value == 'logout') {
            authProvider.signOut();
          } else if (value == 'about') {
            showAboutAppSheet(context);
          } else if (value == 'update') {
            checkForUpdate(context);
          } else if (value is int) {
            AppNavigation.tabIndex.value = value;
          }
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
          PopupMenuItem<dynamic>(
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
            PopupMenuItem<dynamic>(
              value: e.page,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: _MenuTile(
                icon: e.icon,
                label: e.label,
                selected: e.page == current,
              ),
            ),

          // Séparateur avant « À propos », la mise à jour et la déconnexion
          const PopupMenuItem<dynamic>(
            enabled: false,
            height: 12,
            child: Divider(color: Colors.white24, height: 1),
          ),

          // Vérifier les mises à jour sur GitHub
          PopupMenuItem<dynamic>(
            value: 'update',
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(Icons.system_update_rounded,
                        size: 20, color: AppColors.accentGold),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'فركسلي على نسخة جديدة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, size: 20, color: Colors.white54),
                ],
              ),
            ),
          ),

          // À propos de l'application
          PopupMenuItem<dynamic>(
            value: 'about',
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(Icons.info_outline_rounded,
                        size: 20, color: AppColors.accentGold),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'حول التطبيق',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, size: 20, color: Colors.white54),
                ],
              ),
            ),
          ),

          // Option de déconnexion (Logout)
          PopupMenuItem<dynamic>(
            value: 'logout',
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(Icons.logout_rounded, size: 20, color: Colors.redAccent),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      ' سكرلي البرنامج',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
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