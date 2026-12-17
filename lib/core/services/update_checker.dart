import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_colors.dart';

/// ============================================================
/// Dépôt GitHub à interroger.
/// ⚠️ À REMPLACER par ton repo, ex : 'toncompte/mechaoui_foot'
/// ============================================================
const String kGitHubRepo = 'https://github.com/tifolu/mechaoui-wembly.git';

/// Clé SharedPreferences : version ignorée par l'utilisateur
/// (pour ne pas réafficher l'alerte au démarrage pour la même version)
const String _kDismissedUpdateTag = 'dismissed_update_tag';

/// Informations récupérées depuis GitHub Releases
class GithubReleaseInfo {
  final String tagName;
  final String? apkUrl; // asset .apk s'il existe
  final String releasePageUrl;

  const GithubReleaseInfo({
    required this.tagName,
    required this.apkUrl,
    required this.releasePageUrl,
  });

  /// Nom d'affichage propre, ex : 'v1.2.4'
  String get displayTag => tagName.startsWith('v') ? tagName : 'v$tagName';
}

/// Compare deux versions "1.2.3" / "v1.2.4".
/// Retourne true si [remote] est strictement plus récente que [local].
bool isNewerVersion(String remote, String local) {
  List<int> parse(String v) => v
      .replaceAll(RegExp(r'^[vV]\s*'), '')
      .split('.')
      .map((e) => int.tryParse(e.trim()) ?? 0)
      .toList();

  final r = parse(remote);
  final l = parse(local);
  final len = r.length > l.length ? r.length : l.length;

  for (var i = 0; i < len; i++) {
    final rv = i < r.length ? r[i] : 0;
    final lv = i < l.length ? l[i] : 0;
    if (rv != lv) return rv > lv;
  }
  return false;
}

/// Interroge l'API GitHub Releases (dernière release publiée).
Future<GithubReleaseInfo?> fetchLatestRelease() async {
  final uri =
  Uri.parse('https://api.github.com/repos/$kGitHubRepo/releases/latest');
  final response = await http
      .get(uri, headers: {'Accept': 'application/vnd.github+json'})
      .timeout(const Duration(seconds: 12));

  if (response.statusCode != 200) return null;

  final data = jsonDecode(response.body) as Map<String, dynamic>;
  final tag = (data['tag_name'] as String?) ?? '';
  if (tag.isEmpty) return null;

  // Cherche un asset .apk dans la release (s'il existe)
  String? apkUrl;
  final assets = (data['assets'] as List?) ?? const [];
  for (final asset in assets) {
    final name = (asset['name'] as String?)?.toLowerCase() ?? '';
    if (name.endsWith('.apk')) {
      apkUrl = asset['browser_download_url'] as String?;
      break;
    }
  }

  return GithubReleaseInfo(
    tagName: tag,
    apkUrl: apkUrl,
    releasePageUrl: (data['html_url'] as String?) ??
        'https://github.com/$kGitHubRepo/releases',
  );
}

/// Vérification MANUELLE (depuis le menu « فركسلي على نسخة جديدة ») :
/// affiche un chargement puis le résultat, quel qu'il soit.
Future<void> checkForUpdate(BuildContext context) async {
  // Dialog de chargement stylé
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const _CheckingDialog(),
  );

  GithubReleaseInfo? release;
  String? error;

  try {
    final info = await PackageInfo.fromPlatform();
    release = await fetchLatestRelease();
    if (release != null) {
      final hasUpdate = isNewerVersion(release.tagName, info.version);
      release = hasUpdate ? release : null; // null = à jour
    }
  } catch (e) {
    error = e.toString();
  }

  if (!context.mounted) return;
  Navigator.pop(context); // ferme le dialog de chargement

  if (!context.mounted) return;

  if (error != null) {
    _showResultDialog(
      context,
      title: 'ثمة مشكلة',
      icon: Icons.wifi_off_rounded,
      iconColor: Colors.orangeAccent,
      message: 'ما نجمتش نتحقق من النسخة.\nأتأكد من الإنترنت وعاود المحاولة.',
      actions: [_closeButton(context)],
    );
    return;
  }

  if (release == null) {
    // À jour
    _showResultDialog(
      context,
      title: 'عندك آخر نسخة',
      icon: Icons.verified_rounded,
      iconColor: Colors.greenAccent,
      message: 'التطبيق متاعك مريقل،  عندك آخر نسخة ',
      actions: [_closeButton(context)],
    );
    return;
  }

  // Nouvelle version disponible
  _showNewReleaseDialog(context, release);
}

/// Vérification AUTOMATIQUE au démarrage de l'application :
/// silencieuse (aucun message si tout va bien), et n'affiche l'alerte
/// qu'une seule fois par version (mémorisée dans SharedPreferences).
Future<void> silentUpdateCheck(BuildContext context) async {
  try {
    // Petit délai pour laisser l'app démarrer tranquillement
    await Future.delayed(const Duration(seconds: 3));

    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();
    final release = await fetchLatestRelease();

    if (release == null) return; // pas de release ou erreur réseau
    if (!isNewerVersion(release.tagName, info.version)) return; // à jour

    // L'utilisateur a déjà repoussé cette version : on ne le relance pas
    if (prefs.getString(_kDismissedUpdateTag) == release.tagName) return;

    if (!context.mounted) return;
    _showNewReleaseDialog(context, release);
  } catch (_) {
    // Silencieux : aucune erreur visible au démarrage
  }
}

/// Ouvre l'APK (ou la page Releases) dans le navigateur
Future<void> _launchDownload(GithubReleaseInfo release) async {
  final url = Uri.parse(release.apkUrl ?? release.releasePageUrl);
  if (await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}

Widget _closeButton(BuildContext context) {
  return FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: Colors.grey.shade200,
      foregroundColor: Colors.grey.shade800,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: () => Navigator.pop(context),
    child: const Text('سكر', style: TextStyle(fontWeight: FontWeight.bold)),
  );
}

/// Dialog « nouvelle version disponible » avec mémorisation du repoussement
void _showNewReleaseDialog(BuildContext context, GithubReleaseInfo release) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: EdgeInsets.zero,
      title: Container(
        padding: const EdgeInsets.all(16),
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
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.rocket_launch_rounded,
                  color: AppColors.accentGold, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'فمة نسخة جديدة 🎉',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      content: Text(
        'نسخة جديدة متوفرة : ${release.displayTag}\nنزّلها من توة.',
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 15, color: AppColors.navyDark, height: 1.6),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        // « حلّني بعدين » : mémorise la version pour ne plus la reproposer
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.grey.shade200,
            foregroundColor: Colors.grey.shade800,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_kDismissedUpdateTag, release.tagName);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child:
          const Text('حلّني بعدين', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.bluePrimary,
            foregroundColor: Colors.white,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.download_rounded, size: 20),
          label: Text(
            release.apkUrl != null ? 'تنزّل النسخة' : 'شوف الصفحة',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => _launchDownload(release),
        ),
      ],
    ),
  );
}

/// Dialog de résultat générique (à jour / erreur)
void _showResultDialog(
    BuildContext context, {
      required String title,
      required IconData icon,
      required Color iconColor,
      required String message,
      required List<Widget> actions,
    }) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: EdgeInsets.zero,
      title: Container(
        padding: const EdgeInsets.all(16),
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
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 15, color: AppColors.navyDark, height: 1.6),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: actions,
    ),
  );
}

/// Dialog de chargement pendant la vérification
class _CheckingDialog extends StatelessWidget {
  const _CheckingDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.navy,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.accentGold),
          const SizedBox(height: 18),
          const Text(
            'نفركس على نسخة جديدة...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'GitHub',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
          ),
        ],
      ),
    );
  }
}