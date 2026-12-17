import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/constants/app_colors.dart';

/// Ouvre la fiche « À propos de l'application » en bas d'écran.
void showAboutAppSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _AboutAppSheet(),
  );
}

class _AboutAppSheet extends StatefulWidget {
  const _AboutAppSheet();

  @override
  State<_AboutAppSheet> createState() => _AboutAppSheetState();
}

class _AboutAppSheetState extends State<_AboutAppSheet> {
  /// Version lue dynamiquement depuis le package (pubspec.yaml)
  String _version = '...';
  String _buildNumber = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _version = info.version;        // ex : '1.0.1'
          _buildNumber = info.buildNumber; // ex : '2'
        });
      }
    } catch (_) {
      // En cas d'échec, on laisse '...' (ne doit jamais arriver en pratique)
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête dégradé pleine largeur (sans marge négative)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Text(
                  'حول التطبيق',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Positioned(
                  left: -8,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Corps : padding horizontal 20
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icône de l'application
                Center(
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.na7laPrimary.withValues(alpha: 0.6),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.bluePrimary.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo.jpeg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.sports_soccer,
                          size: 40,
                          color: AppColors.na7laPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Mechaoui Wembly FC (MWF)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Description de l'application
                const _AboutParagraph(
                  ' Mechaoui Wembly FC هو تطبيق موبايل يقدم فريقين : النحلة (Na7la) و الذباب (Blue). '
                      'يعرض إحصائيات المباريات و الملاعبية مع تتبع النتائج و النقاط، '
                      'و يمكّن المسؤول من تحديد تشكيلة الفريقين لكل مباراة قادمة، '
                      'حيث نقوم ببرمجة و تنظيم مقابلات بشكل منتظم. '
                      'كما يمكن للمستخدم متابعة أخبار الجمعية و التعليق عليها و مشاركة رأيه.',
                ),
                const SizedBox(height: 14),

                // Fonctionnalités principales
                const Column(
                  children: [
                    _AboutFeature(
                      icon: Icons.leaderboard_rounded,
                      text: 'إحصائيات المباريات و الملاعبية مع نسب الفوز',
                    ),
                    _AboutFeature(
                      icon: Icons.groups_rounded,
                      text: 'تشكيلة Na7la و Blue لكل مباراة (للمسؤول)',
                    ),
                    _AboutFeature(
                      icon: Icons.sports_soccer_rounded,
                      text: 'تسجيل النتائج و برمجة المباريات',
                    ),
                    _AboutFeature(
                      icon: Icons.newspaper_rounded,
                      text: 'متابعة الأخبار و التعليق عليها',
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Version de l'application (lue dynamiquement depuis le package)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.bluePrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.bluePrimary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      _buildNumber.isEmpty
                          ? 'الإصدار : v$_version'
                          : 'الإصدار : v$_version ($_buildNumber)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.blueDarkText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Créateur
                const Center(
                  child: Text(
                    'من إنجاز اللاعب  Axial',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.na7laDarkText,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutParagraph extends StatelessWidget {
  final String text;

  const _AboutParagraph(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.7,
          color: Color(0xFF1E293B),
        ),
      ),
    );
  }
}

class _AboutFeature extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AboutFeature({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.na7laPrimary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
        ],
      ),
    );
  }
}