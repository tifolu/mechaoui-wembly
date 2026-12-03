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
import '../../providers/auth_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/glossy_button.dart';
import '../widgets/match_poster_widget.dart';
import '../widgets/matches_validation_sheet.dart';
import '../widgets/team_share_gauge.dart';

class AdminMatchScreen extends StatefulWidget {
  final List<String> availablePlayers;

  const AdminMatchScreen({super.key, required this.availablePlayers});

  @override
  State<AdminMatchScreen> createState() => _AdminMatchScreenState();
}

class _AdminMatchScreenState extends State<AdminMatchScreen> {
  final _titleController = TextEditingController();
  bool _isCustomTitle = false;
  int? _lastAutoMatchNumber;

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 20, minute: 0);

  String get _formattedDate =>
      '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';
  String get _formattedTime =>
      '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

  final List<String> _na7laSelected = [];
  final List<String> _blueSelected = [];

  int _na7laScore = 0;
  int _blueScore = 0;
  bool _isCompleted = false;
  bool _compositionValidated = false;

  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isGenerating = false;

  static const List<String> _positionOrder = [
    'Gardien',
    'Défenseur',
    'Milieu',
    'Attaquant',
    'Polyvalent',
  ];
  static const String _undefinedPosition = 'Non défini';

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _syncAutoMatchTitle(int matchesCount) {
    final nextNumber = matchesCount + 1;
    if (!_isCustomTitle && _lastAutoMatchNumber != nextNumber) {
      _lastAutoMatchNumber = nextNumber;
      _titleController.text = 'مقابلة عدد $nextNumber';
    }
  }

  Future<void> _pickDate() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;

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

  Future<void> _pickTime() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;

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
        return 'assets/images/polyvalent.png';
      default:
        return 'assets/images/polyvalent.png';
    }
  }

  void _openPlayerSelector(String teamName, List<String> selectedList, Color teamColor) {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;

    final otherTeam = teamName == 'Na7la Team' ? _blueSelected : _na7laSelected;
    final byName = {for (final p in context.read<PlayerProvider>().allPlayers) p.name: p};
    final availableNames = widget.availablePlayers.toSet().toList();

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
              for (final name in availableNames) {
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
                        _compositionValidated = false;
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

  Widget _buildStatusRadioOption({
    required bool value,
    required String label,
    required IconData icon,
    required Color activeColor,
  }) {
    final bool isSelected = _isCompleted == value;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _isCompleted = value;
            if (!_isCompleted) {
              _na7laScore = 0;
              _blueScore = 0;
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeColor.withValues(alpha: 0.10) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? activeColor : Colors.grey.shade300,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Radio<bool>(
                value: value,
                activeColor: activeColor,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              Icon(
                icon,
                size: 16,
                color: isSelected ? activeColor : Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? activeColor : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generateAndDownloadImage(MatchModel match) async {
    setState(() => _isGenerating = true);
    try {
      final imageBytes = await _screenshotController.captureFromWidget(
        Material(
          color: Colors.transparent,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MatchPosterWidget(match: match),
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

  Future<void> _generateAndShareImage(MatchModel match) async {
    setState(() => _isGenerating = true);
    try {
      final imageBytes = await _screenshotController.captureFromWidget(
        Material(
          color: Colors.transparent,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MatchPosterWidget(match: match),
          ),
        ),
        delay: const Duration(milliseconds: 100),
      );

      final output = await getTemporaryDirectory();
      final file = File('${output.path}/match_poster.png');
      await file.writeAsBytes(imageBytes);

      final dt = match.createdAt ?? _selectedDate;
      final dateStr =
          '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

      final caption =
          '⚽ Feuille de match - ${match.title} ($dateStr) à ${match.time}\n#MechaouiWembly #Na7laVsBlue';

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

  void _openCompositionDialog({required bool isAdmin, required MatchModel currentMatch}) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) => Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      gradient: LinearGradient(
                        colors: [
                          AppColors.bluePrimary,
                          AppColors.primaryHeader,
                          AppColors.na7laPrimary,
                        ],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.groups_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isAdmin ? 'عرض وتأكيد تشكيلة الفريقين' : 'التشكيلة الرسمية',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Na7la (${currentMatch.na7laPlayers.length}/9) • Blue (${currentMatch.bluePlayers.length}/9)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: currentMatch.isCompleted
                                    ? AppColors.bluePrimary.withValues(alpha: 0.12)
                                    : AppColors.na7laPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                currentMatch.isCompleted
                                    ? '${currentMatch.na7laScore} - ${currentMatch.blueScore} • منتهية'
                                    : '0 - 0 • غير منتهية',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentMatch.isCompleted
                                      ? AppColors.blueDarkText
                                      : AppColors.na7laDarkText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: FittedBox(
                            child: MatchPosterWidget(match: currentMatch),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.na7laPrimary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isGenerating
                                    ? null
                                    : () async {
                                  setDialogState(() {});
                                  await _generateAndDownloadImage(currentMatch);
                                  if (dialogContext.mounted) setDialogState(() {});
                                },
                                icon: const Icon(Icons.download, color: Colors.white, size: 18),
                                label: const Text(
                                  'تحميل الأبيص',
                                  style: TextStyle(color: Colors.white, fontSize: 12.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.bluePrimary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isGenerating
                                    ? null
                                    : () async {
                                  setDialogState(() {});
                                  await _generateAndShareImage(currentMatch);
                                  if (dialogContext.mounted) setDialogState(() {});
                                },
                                icon: const Icon(Icons.share, color: Colors.white, size: 18),
                                label: const Text(
                                  'مشاركة',
                                  style: TextStyle(color: Colors.white, fontSize: 12.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (isAdmin) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _compositionValidated
                                    ? AppColors.bluePrimary
                                    : AppColors.na7laPrimary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  _compositionValidated = true;
                                });
                                Navigator.pop(dialogContext);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تمت المصادقة على تشكيلة الفريقين'),
                                  ),
                                );
                              },
                              icon: Icon(
                                _compositionValidated
                                    ? Icons.check_circle
                                    : Icons.verified_user_outlined,
                                color: Colors.white,
                                size: 19,
                              ),
                              label: Text(
                                _compositionValidated
                                    ? 'التشكيلة مؤكدة ✓'
                                    : 'تأكيد التشكيلة الرسمية',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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

  Future<void> _saveMatch() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;

    final int scoreToSaveNa7la = _isCompleted ? _na7laScore : 0;
    final int scoreToSaveBlue = _isCompleted ? _blueScore : 0;
    final String statusLabel = _isCompleted ? 'منتهية' : 'غير منتهية';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حفظ المباراة ؟'),
          content: Text(
            _isCompleted
                ? 'سيتم حفظ المباراة بحالة "منتهية" ونتيجة $scoreToSaveNa7la - $scoreToSaveBlue لتاريخ $_formattedDate على الساعة $_formattedTime.'
                : 'سيتم تسجيل المباراة بحالة "$statusLabel" ونتيجة ابتدائية 0 - 0 لتاريخ $_formattedDate على الساعة $_formattedTime. يمكنك تأكيدها وإدخال النتيجة لاحقاً.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final DateTime customMatchDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final match = MatchModel(
      id: '',
      title: _titleController.text.trim(),
      time: _formattedTime,
      na7laPlayers: List<String>.from(_na7laSelected),
      bluePlayers: List<String>.from(_blueSelected),
      na7laScore: scoreToSaveNa7la,
      blueScore: scoreToSaveBlue,
      isCompleted: _isCompleted,
      createdAt: customMatchDateTime,
    );

    try {
      await context.read<MatchProvider>().saveMatchWithDate(match, customMatchDateTime);
      if (mounted) {
        setState(() {
          _na7laScore = scoreToSaveNa7la;
          _blueScore = scoreToSaveBlue;
          _isCustomTitle = false;
          _compositionValidated = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCompleted
                  ? 'تم حفظ المباراة المؤكدة ($scoreToSaveNa7la - $scoreToSaveBlue)'
                  : 'تم إنشاء المباراة بحالة "غير منتهية" ونتيجة 0-0',
            ),
          ),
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

  MatchModel _getMatchForDisplay({required bool listen}) {
    final auth = listen ? context.watch<AuthProvider>() : context.read<AuthProvider>();

    if (!auth.isAdmin) {
      final matchProvider =
      listen ? context.watch<MatchProvider>() : context.read<MatchProvider>();
      final latestAny =
      matchProvider.matches.isNotEmpty ? matchProvider.matches.first : null;
      final latest = latestAny ?? matchProvider.latestCompletedMatch;
      if (latest != null) {
        return latest;
      }
    }

    return MatchModel(
      id: 'temp_id',
      title: _titleController.text.trim(),
      time: _formattedTime,
      na7laPlayers: _na7laSelected,
      bluePlayers: _blueSelected,
      na7laScore: _isCompleted ? _na7laScore : 0,
      blueScore: _isCompleted ? _blueScore : 0,
      isCompleted: _isCompleted,
      createdAt: _selectedDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final matchProvider = context.watch<MatchProvider>();
    final isAdmin = auth.isAdmin;

    _syncAutoMatchTitle(matchProvider.matches.length);

    final currentMatch = _getMatchForDisplay(listen: true);
    final bool hasAdminComposition =
        _na7laSelected.isNotEmpty || _blueSelected.isNotEmpty;
    final bool hasUserComposition =
        currentMatch.na7laPlayers.isNotEmpty || currentMatch.bluePlayers.isNotEmpty;
    final bool canViewComposition =
        !_isGenerating && (isAdmin ? hasAdminComposition : hasUserComposition);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          leading: const AppMenuButton(),
          title: const Text(
            'التشكيلة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          flexibleSpace: Container(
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
            ),
          ),
          backgroundColor: AppColors.primaryHeader,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAdmin) ...[
                // Accès rapide à la validation des matchs enregistrés
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.navy,
                      side: BorderSide(color: AppColors.bluePrimary.withValues(alpha: 0.35)),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => showMatchesValidationSheet(context),
                    icon: const Icon(Icons.fact_check_outlined, color: AppColors.bluePrimary),
                    label: Text(
                      'تأكيد المباريات (${matchProvider.pendingMatches.length} غير منتهية)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 1. Titre automatique (nombre de matchs + 1), DatePicker et TimePicker
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.bluePrimary.withValues(alpha: 0.16),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.bluePrimary.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          gradient: LinearGradient(
                            colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            TextField(
                              controller: _titleController,
                              decoration: InputDecoration(
                                labelText:
                                'عنوان المباراة : ${matchProvider.matches.length + 1}',
                                prefixIcon: const Icon(
                                  Icons.tag_rounded,
                                  color: AppColors.bluePrimary,
                                  size: 20,
                                ),
                                suffixIcon: _isCustomTitle
                                    ? IconButton(
                                  tooltip: 'استعادة رقم المباراة',
                                  icon: const Icon(Icons.autorenew_rounded),
                                  onPressed: () {
                                    setState(() {
                                      _isCustomTitle = false;
                                      _lastAutoMatchNumber = null;
                                      _syncAutoMatchTitle(matchProvider.matches.length);
                                    });
                                  },
                                )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                isDense: true,
                              ),
                              onChanged: (val) {
                                final expected =
                                    'مقابلة عدد ${matchProvider.matches.length + 1}';
                                setState(() {
                                  _isCustomTitle = val.trim() != expected;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: InkWell(
                                    onTap: _pickDate,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InputDecorator(
                                      decoration: InputDecoration(
                                        labelText: 'تاريخ المباراة',
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        isDense: true,
                                        prefixIcon: const Icon(
                                          Icons.calendar_today,
                                          size: 18,
                                          color: AppColors.bluePrimary,
                                        ),
                                      ),
                                      child: Text(
                                        _formattedDate,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: InkWell(
                                    onTap: _pickTime,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InputDecorator(
                                      decoration: InputDecoration(
                                        labelText: 'توقيت المباراة',
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        isDense: true,
                                        prefixIcon: const Icon(
                                          Icons.access_time,
                                          size: 18,
                                          color: AppColors.na7laPrimary,
                                        ),
                                      ),
                                      child: Text(
                                        _formattedTime,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                // Boutons de sélection des 9 joueurs par équipe
                Row(
                  children: [
                    Expanded(
                      child: GlossyButton(
                        topColor: AppColors.na7laPrimary,
                        bottomColor: AppColors.na7laPrimary.withValues(alpha: 0.75),
                        onPressed: () =>
                            _openPlayerSelector('Na7la Team', _na7laSelected, AppColors.na7laPrimary),
                        icon: Icons.group,
                        label: 'Na7la (${_na7laSelected.length}/9)',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlossyButton(
                        topColor: AppColors.bluePrimary,
                        bottomColor: AppColors.bluePrimary.withValues(alpha: 0.75),
                        onPressed: () =>
                            _openPlayerSelector('Blue Team', _blueSelected, AppColors.bluePrimary),
                        icon: Icons.group,
                        label: 'Blue (${_blueSelected.length}/9)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // 2. État du match via boutons radio élégants & saisie des scores
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.na7laPrimary.withValues(alpha: 0.18),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.bluePrimary.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          gradient: LinearGradient(
                            colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                        child: Column(
                          children: [
                            RadioGroup<bool>(
                              groupValue: _isCompleted,
                              onChanged: (newVal) {
                                if (newVal == null) return;
                                setState(() {
                                  _isCompleted = newVal;
                                  if (!_isCompleted) {
                                    _na7laScore = 0;
                                    _blueScore = 0;
                                  }
                                });
                              },
                              child: Row(
                                children: [
                                  _buildStatusRadioOption(
                                    value: false,
                                    label: 'غير منتهية (0-0)',
                                    icon: Icons.schedule_rounded,
                                    activeColor: AppColors.na7laPrimary,
                                  ),
                                  const SizedBox(width: 10),
                                  _buildStatusRadioOption(
                                    value: true,
                                    label: 'منتهية (تسجيل النتيجة)',
                                    icon: Icons.verified_rounded,
                                    activeColor: AppColors.bluePrimary,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove, color: Colors.black45),
                                      onPressed: _isCompleted
                                          ? () => setState(() =>
                                      _na7laScore = (_na7laScore > 0) ? _na7laScore - 1 : 0)
                                          : null,
                                    ),
                                    Text(
                                      '$_na7laScore',
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.na7laPrimary,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add, color: Colors.black45),
                                      onPressed: _isCompleted
                                          ? () => setState(() => _na7laScore++)
                                          : null,
                                    ),
                                  ],
                                ),
                                const Text(
                                  'VS',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove, color: Colors.black45),
                                      onPressed: _isCompleted
                                          ? () => setState(() =>
                                      _blueScore = (_blueScore > 0) ? _blueScore - 1 : 0)
                                          : null,
                                    ),
                                    Text(
                                      '$_blueScore',
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.blueDarkText,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add, color: Colors.black45),
                                      onPressed: _isCompleted
                                          ? () => setState(() => _blueScore++)
                                          : null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Carte sport pour les utilisateurs simples : dernier match, score et état
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.bluePrimary.withValues(alpha: 0.22),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.bluePrimary.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          gradient: LinearGradient(
                            colors: [
                              AppColors.bluePrimary,
                              AppColors.primaryHeader,
                              AppColors.na7laPrimary,
                            ],
                            begin: Alignment.centerRight,
                            end: Alignment.centerLeft,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.sports_soccer_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'آخر مباراة مسجلة',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    currentMatch.title.isEmpty
                                        ? 'مقابلة'
                                        : currentMatch.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                currentMatch.time,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Na7la ${currentMatch.na7laScore}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.na7laPrimary,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    '-',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${currentMatch.blueScore} Blue',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.blueDarkText,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: currentMatch.isCompleted
                                    ? AppColors.bluePrimary.withValues(alpha: 0.12)
                                    : AppColors.na7laPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: currentMatch.isCompleted
                                      ? AppColors.bluePrimary.withValues(alpha: 0.35)
                                      : AppColors.na7laPrimary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                currentMatch.isCompleted ? 'منتهية' : 'غير منتهية',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: currentMatch.isCompleted
                                      ? AppColors.blueDarkText
                                      : AppColors.na7laDarkText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Carte sport d'accès à la composition (affichage, validation, téléchargement et partage)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.bluePrimary.withValues(alpha: 0.18),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.bluePrimary.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 4,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        gradient: LinearGradient(
                          colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 4,
                                    height: 18,
                                    decoration: const BoxDecoration(
                                      borderRadius: BorderRadius.all(Radius.circular(4)),
                                      gradient: LinearGradient(
                                        colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'تشكيلة الفريقين',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ],
                              ),
                              if (isAdmin)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: !hasAdminComposition
                                        ? Colors.grey.withValues(alpha: 0.14)
                                        : (_compositionValidated
                                        ? AppColors.bluePrimary.withValues(alpha: 0.12)
                                        : AppColors.na7laPrimary.withValues(alpha: 0.12)),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    !hasAdminComposition
                                        ? 'لم يتم الاختيار'
                                        : (_compositionValidated
                                        ? 'مصادق عليها ✓'
                                        : 'بانتظار التأكيد'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: !hasAdminComposition
                                          ? Colors.grey.shade700
                                          : (_compositionValidated
                                          ? AppColors.blueDarkText
                                          : AppColors.na7laDarkText),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.bluePrimary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade300,
                              disabledForegroundColor: Colors.grey.shade600,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: canViewComposition
                                ? () => _openCompositionDialog(
                              isAdmin: isAdmin,
                              currentMatch: currentMatch,
                            )
                                : null,
                            icon: const Icon(Icons.sports_soccer_rounded),
                            label: Text(
                              isAdmin
                                  ? (hasAdminComposition
                                  ? 'عرض وتأكيد التشكيلة / تحميل ومشاركة'
                                  : 'اختر لاعبين لعرض التشكيلة')
                                  : (hasUserComposition
                                  ? 'عرض التشكيلة / تحميل ومشاركة'
                                  : 'لا توجد تشكيلة متاحة حالياً'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Enregistrement du match (Réservé aux Admin)
              if (isAdmin) ...[
                GlossyButton(
                  topColor: const Color(0xFF22C55E),
                  bottomColor: const Color(0xFF166534),
                  icon: Icons.save_rounded,
                  label: _isCompleted
                      ? 'حفظ المباراة (منتهية)'
                      : 'حفظ المباراة (غير منتهية 0-0)',
                  onPressed: (_na7laSelected.isEmpty && _blueSelected.isEmpty) ? null : _saveMatch,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}