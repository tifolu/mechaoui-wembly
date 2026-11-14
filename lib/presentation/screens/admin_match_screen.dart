import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/match_model.dart';
import '../../data/models/player_model.dart';
import '../../providers/match_provider.dart';
import '../../providers/player_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/glossy_button.dart';
import '../widgets/match_poster_widget.dart';
import '../widgets/team_share_gauge.dart';

class AdminMatchScreen extends StatefulWidget {
  final List<String> availablePlayers;

  const AdminMatchScreen({super.key, required this.availablePlayers});

  @override
  State<AdminMatchScreen> createState() => _AdminMatchScreenState();
}

class _AdminMatchScreenState extends State<AdminMatchScreen> {
  final _titleController = TextEditingController(text: "Match #24");

  // Gestion de la date et de l'heure sous forme d'objets DateTime et TimeOfDay
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 20, minute: 0);

  String get _formattedDate => '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';
  String get _formattedTime => '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

  final List<String> _na7laSelected = [];
  final List<String> _blueSelected = [];

  int _na7laScore = 0;
  int _blueScore = 0;

  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isGenerating = false;

  /// Ordre d'affichage des sections dans la fenêtre de sélection
  static const List<String> _positionOrder = [
    'Gardien',
    'Défenseur',
    'Milieu',
    'Attaquant',
    'Polyvalent',
  ];
  static const String _undefinedPosition = 'Non défini';

  /// Sélecteur de date natif (DatePicker)
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
      locale: const Locale('ar', 'AE'),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// Sélecteur d'heure natif (TimePicker)
  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  /// Retourne le chemin de l'asset image en fonction du poste du joueur
  String _getAssetPathForPosition(String pos) {
    switch (pos.toLowerCase()) {
      case 'gardien':
        return 'assets/images/gardien.png';
      case 'défenseur':
        return 'assets/images/defenseur.png';
      case 'attaquant':
        return 'assets/images/attaquant.png';
      case 'milieu':
        return 'assets/images/milieu.png';
      case 'polyvalent':
        return 'assets/images/plyvalent.png';
      default:
        return 'assets/images/plyvalent.png';
    }
  }

  /// Ouvre la fenêtre de sélection : recherche, groupement par poste, jauge Na7la / Blue.
  void _openPlayerSelector(String teamName, List<String> selectedList, Color teamColor) {
    final isNa7la = teamName == 'Na7la Team';
    final otherTeam = isNa7la ? _blueSelected : _na7laSelected;

    final byName = {for (final p in context.read<PlayerProvider>().allPlayers) p.name: p};

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final tempSelected = List<String>.from(selectedList);
        String searchQuery = '';

        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              final int count = tempSelected.length;
              final double percentage = count >= 9 ? 1.0 : count / 9;

              final groups = <String, List<String>>{
                for (final pos in _positionOrder) pos: <String>[],
                _undefinedPosition: <String>[],
              };
              for (final name in widget.availablePlayers) {
                if (searchQuery.isNotEmpty &&
                    !name.toLowerCase().contains(searchQuery.toLowerCase())) {
                  continue;
                }
                final pos = byName[name]?.position ?? '';
                groups[_positionOrder.contains(pos) ? pos : _undefinedPosition]!.add(name);
              }

              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Row(
                  children: [
                    Icon(Icons.sports_soccer, color: teamColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'اختيار تشكيلة : $teamName',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 520,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المختارون : $count / 9',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: count == 9 ? Colors.green.shade700 : Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            '${(percentage * 100).toInt()}%',
                            style: TextStyle(fontWeight: FontWeight.bold, color: teamColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: percentage,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(teamColor),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'بحث عن لاعب...',
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                          contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onChanged: (val) => setDialogState(() => searchQuery = val),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final entry in groups.entries)
                              if (entry.value.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Image.asset(
                                        _getAssetPathForPosition(entry.key),
                                        width: 18,
                                        height: 18,
                                        errorBuilder: (c, e, s) =>
                                        const Icon(Icons.sports, size: 18),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        entry.key,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: teamColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                for (final name in entry.value)
                                  _buildSelectorTile(
                                    name: name,
                                    player: byName[name],
                                    isSelected: tempSelected.contains(name),
                                    isInOtherTeam: otherTeam.contains(name),
                                    teamColor: teamColor,
                                    onToggle: (selected) {
                                      setDialogState(() {
                                        if (selected) {
                                          if (tempSelected.length < 9) {
                                            tempSelected.add(name);
                                          } else {
                                            ScaffoldMessenger.of(ctx).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'الحد الأقصى هو 9 لاعبين لكل فريق !'),
                                              ),
                                            );
                                          }
                                        } else {
                                          tempSelected.remove(name);
                                        }
                                      });
                                    },
                                  ),
                                const SizedBox(height: 6),
                              ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: teamColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      setState(() {
                        selectedList
                          ..clear()
                          ..addAll(tempSelected);
                      });
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('تأكيد التشكيلة'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSelectorTile({
    required String name,
    required Player? player,
    required bool isSelected,
    required bool isInOtherTeam,
    required Color teamColor,
    required ValueChanged<bool> onToggle,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: isSelected ? teamColor.withValues(alpha: 0.1) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isSelected ? teamColor : Colors.grey.shade200),
      ),
      child: CheckboxListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        secondary: Image.asset(
          _getAssetPathForPosition(player?.position ?? ''),
          width: 22,
          height: 22,
          errorBuilder: (c, e, s) => const Icon(Icons.sports, size: 22),
        ),
        title: Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: isInOtherTeam ? Colors.grey : Colors.black87,
            decoration: isInOtherTeam ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: player == null
            ? null
            : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: TeamShareGauge(
            na7laScore: player.na7laScore,
            blueScore: player.blueScore,
            height: 14,
          ),
        ),
        value: isSelected,
        activeColor: teamColor,
        onChanged: isInOtherTeam ? null : (bool? value) => onToggle(value == true),
      ),
    );
  }

  Future<void> _generateAndDownloadImage() async {
    setState(() => _isGenerating = true);
    try {
      final imageBytes = await _screenshotController.captureFromWidget(
        Material(
          color: Colors.transparent,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MatchPosterWidget(match: _buildCurrentMatch()),
          ),
        ),
        delay: const Duration(milliseconds: 100),
      );

      await Gal.putImageBytes(imageBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image téléchargée avec succès dans la galerie !')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du téléchargement : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _generateAndShareImage() async {
    setState(() => _isGenerating = true);
    try {
      final imageBytes = await _screenshotController.captureFromWidget(
        Material(
          color: Colors.transparent,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MatchPosterWidget(match: _buildCurrentMatch()),
          ),
        ),
        delay: const Duration(milliseconds: 100),
      );

      final output = await getTemporaryDirectory();
      final file = File('${output.path}/match_poster.png');
      await file.writeAsBytes(imageBytes);

      final caption =
          '⚽ Feuille de match - ${_titleController.text} ($_formattedDate) à $_formattedTime\n#MechaouiWembly #Na7laVsBlue';

      await Clipboard.setData(ClipboardData(text: caption));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 6),
            content: Text(
              'Légende copiée : choisissez Facebook, puis collez-la dans la publication.',
            ),
          ),
        );
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: caption,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du partage : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _saveMatch() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حفظ المباراة ؟'),
          content: Text('سيتم احتساب النتيجة $_na7laScore - $_blueScore في إحصائيات الفريقين.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final match = MatchModel(
      id: '',
      title: _titleController.text,
      time: _formattedTime,
      na7laPlayers: List<String>.from(_na7laSelected),
      bluePlayers: List<String>.from(_blueSelected),
      na7laScore: _na7laScore,
      blueScore: _blueScore,
      isCompleted: true,
    );

    try {
      await context.read<MatchProvider>().saveMatch(match);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ المباراة في الإحصائيات')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'enregistrement : $e')),
        );
      }
    }
  }

  MatchModel _buildCurrentMatch() {
    return MatchModel(
      id: 'temp_id',
      title: _titleController.text,
      time: _formattedTime,
      na7laPlayers: _na7laSelected,
      bluePlayers: _blueSelected,
      na7laScore: _na7laScore,
      blueScore: _blueScore,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentMatch = _buildCurrentMatch();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppMenuButton(),
          title: const Text('التشكيلة', style: TextStyle(color: Colors.white)),
          backgroundColor: AppColors.primaryHeader,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Titre, DatePicker et TimePicker du match
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Titre du match',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          // Bouton DatePicker interactif
                          Expanded(
                            flex: 3,
                            child: InkWell(
                              onTap: _pickDate,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Date du match',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.calendar_today, size: 18),
                                ),
                                child: Text(_formattedDate, style: const TextStyle(fontSize: 14)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Bouton TimePicker interactif
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: _pickTime,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Heure',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                  prefixIcon: Icon(Icons.access_time, size: 18),
                                ),
                                child: Text(_formattedTime, style: const TextStyle(fontSize: 14)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),

              // Boutons de sélection des 9 joueurs par équipe
              Row(
                children: [
                  Expanded(
                    child: GlossyButton(
                      topColor: AppColors.na7laGlossTop,
                      bottomColor: AppColors.na7laGlossBottom,
                      onPressed: () =>
                          _openPlayerSelector('Na7la Team', _na7laSelected, AppColors.na7laPrimary),
                      icon: Icons.group,
                      label: 'Na7la (${_na7laSelected.length}/9)',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlossyButton(
                      topColor: AppColors.blueGlossTop,
                      bottomColor: AppColors.blueGlossBottom,
                      onPressed: () =>
                          _openPlayerSelector('Blue Team', _blueSelected, AppColors.bluePrimary),
                      icon: Icons.group,
                      label: 'Blue (${_blueSelected.length}/9)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              // 2. Saisie des scores
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, color: Colors.black45),
                            onPressed: () => setState(
                                    () => _na7laScore = (_na7laScore > 0) ? _na7laScore - 1 : 0),
                          ),
                          Text('$_na7laScore',
                              style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.na7laPrimary)),
                          IconButton(
                            icon: const Icon(Icons.add, color: Colors.black45),
                            onPressed: () => setState(() => _na7laScore++),
                          ),
                        ],
                      ),
                      const Text('VS',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, color: Colors.black45),
                            onPressed: () => setState(
                                    () => _blueScore = (_blueScore > 0) ? _blueScore - 1 : 0),
                          ),
                          Text('$_blueScore',
                              style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.blueDarkText)),
                          IconButton(
                            icon: const Icon(Icons.add, color: Colors.black45),
                            onPressed: () => setState(() => _blueScore++),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Aperçu interactif du Poster
              const Text('التشكيلة :',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Center(
                child: FittedBox(
                  child: MatchPosterWidget(match: currentMatch),
                ),
              ),
              const SizedBox(height: 20),

              // Boutons d'action : Télécharger & Partager
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.grey.shade800,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isGenerating ? null : _generateAndDownloadImage,
                      icon: const Icon(Icons.download, color: Colors.white),
                      label: const Text('Télécharger', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1E40AF),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isGenerating ? null : _generateAndShareImage,
                      icon: const Icon(Icons.facebook, color: Colors.white),
                      label: const Text('Partager', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Enregistrement du match (alimente les statistiques)
              GlossyButton(
                topColor: const Color(0xFF22C55E),
                bottomColor: const Color(0xFF166534),
                icon: Icons.save_rounded,
                label: 'حفظ المباراة',
                onPressed: (_na7laSelected.isEmpty && _blueSelected.isEmpty) ? null : _saveMatch,
              ),
            ],
          ),
        ),
      ),
    );
  }
}