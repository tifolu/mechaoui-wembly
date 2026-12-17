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
  bool _showCreationForm = false;

  static const List<int> _teamSizeOptions = [8, 9, 10];
  int _teamSize = 9;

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

  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isGenerating = false;

  final PageController _carouselController = PageController();
  int _carouselPage = 0;
  final _carouselSearchController = TextEditingController();
  String _carouselSearchQuery = '';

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
    _carouselController.dispose();
    _carouselSearchController.dispose();
    super.dispose();
  }

  void _syncAutoMatchTitle(int matchesCount) {
    final nextNumber = matchesCount + 1;
    if (!_isCustomTitle && _lastAutoMatchNumber != nextNumber) {
      _lastAutoMatchNumber = nextNumber;
      _titleController.text = 'مقابلة عدد $nextNumber';
    }
  }

  void _setTeamSize(int size) {
    setState(() {
      _teamSize = size;
      if (_na7laSelected.length > size) {
        _na7laSelected.removeRange(size, _na7laSelected.length);
      }
      if (_blueSelected.length > size) {
        _blueSelected.removeRange(size, _blueSelected.length);
      }
    });
  }

  Future<void> _cancelCreationForm() async {
    final bool hasContent = _na7laSelected.isNotEmpty ||
        _blueSelected.isNotEmpty ||
        _titleController.text.trim().isNotEmpty;

    if (hasContent) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('إلغاء إنشاء المباراة ؟'),
            content: const Text(
                'سيتم مسح جميع البيانات المدخلة (اللاعبون، النتيجة، العنوان).'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child:
                const Text('رجوع', style: TextStyle(color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('تأكيد الإلغاء'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    if (!mounted) return;
    setState(() {
      _showCreationForm = false;
      _titleController.clear();
      _isCustomTitle = false;
      _lastAutoMatchNumber = null;
      _na7laSelected.clear();
      _blueSelected.clear();
      _na7laScore = 0;
      _blueScore = 0;
      _isCompleted = false;
    });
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

  String _formatMatchDate(MatchModel match) {
    final dt = match.createdAt;
    if (dt == null) return match.time;
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y • ${match.time}';
  }

  Decoration _cardDecoration(Color accent) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: accent.withValues(alpha: 0.18), width: 1.2),
    boxShadow: [
      BoxShadow(
        color: AppColors.bluePrimary.withValues(alpha: 0.05),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );

  Widget _cardTopStrip() => Container(
    height: 4,
    width: double.infinity,
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      gradient: LinearGradient(
        colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
      ),
    ),
  );

  Widget _buildSectionHeader(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.bluePrimary),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
      ],
    ),
  );

  void _openPlayerSelector(
      String teamName, List<String> selectedList, Color teamColor) {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;

    final otherTeam = teamName == 'Na7la Team' ? _blueSelected : _na7laSelected;
    final byName = {
      for (final p in context.read<PlayerProvider>().allPlayers) p.name: p
    };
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
              final double percentage =
              count >= _teamSize ? 1.0 : count / _teamSize;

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
                groups[_positionOrder.contains(pos) ? pos : _undefinedPosition]!
                    .add(name);
              }

              return AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                title: Row(
                  children: [
                    Icon(Icons.sports_soccer, color: teamColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'اختيار تشكيلة : $teamName',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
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
                            'المختارون : $count / $_teamSize',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: count == _teamSize
                                  ? Colors.green.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            '${(percentage * 100).toInt()}%',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, color: teamColor),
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
                          valueColor:
                          AlwaysStoppedAnimation<Color>(teamColor),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'بحث عن لاعب...',
                          prefixIcon:
                          const Icon(Icons.search, color: Colors.grey),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        onChanged: (val) =>
                            setDialogState(() => searchQuery = val),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final entry in groups.entries)
                              if (entry.value.isNotEmpty) ...[
                                Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 6),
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
                                          if (tempSelected.length < _teamSize) {
                                            tempSelected.add(name);
                                          } else {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'الحد الأقصى هو $_teamSize لاعبين لكل فريق !'),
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
                    child:
                    const Text('إلغاء', style: TextStyle(color: Colors.grey)),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: teamColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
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
          const SnackBar(
              content: Text('Image téléchargée avec succès dans la galerie !')),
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
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حفظ')),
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
      await context
          .read<MatchProvider>()
          .saveMatchWithDate(match, customMatchDateTime);
      if (mounted) {
        setState(() {
          _na7laScore = scoreToSaveNa7la;
          _blueScore = scoreToSaveBlue;
          _isCustomTitle = false;
          _showCreationForm = false;
          _na7laSelected.clear();
          _blueSelected.clear();
          _carouselPage = 0;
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
          SnackBar(
              content: Text('Erreur lors de l\'enregistrement : $e')),
        );
      }
    }
  }

  Widget _buildTeamDot(Color color) {
    return Container(
      width: 20,
      height: 20,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 5,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTeamDotLabel(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTeamDot(color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  void _goToCarouselPage(int index, int total) {
    if (total == 0) return;
    final int next = ((index % total) + total) % total;
    _carouselController.animateToPage(
      next,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Widget _buildCarouselArrow({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      elevation: 0.5,
      shape: CircleBorder(side: BorderSide(color: Colors.grey.shade300)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 20, color: AppColors.bluePrimary),
        ),
      ),
    );
  }

  Widget _buildCarouselToolbar(int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          _buildCarouselArrow(
              icon: Icons.first_page, onTap: () => _goToCarouselPage(0, total)),
          _buildCarouselArrow(
              icon: Icons.chevron_right,
              onTap: () => _goToCarouselPage(_carouselPage - 1, total)),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              height: 38,
              child: TextField(
                controller: _carouselSearchController,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'بحث عن مباراة...',
                  hintStyle: TextStyle(
                      fontSize: 12, color: Colors.grey.shade500),
                  prefixIcon: const Icon(Icons.search,
                      size: 18, color: Colors.grey),
                  suffixIcon: _carouselSearchQuery.isNotEmpty
                      ? GestureDetector(
                    onTap: () {
                      _carouselSearchController.clear();
                      setState(() => _carouselSearchQuery = '');
                    },
                    child: const Icon(Icons.close,
                        size: 16, color: Colors.grey),
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: AppColors.bluePrimary),
                  ),
                  isDense: true,
                ),
                onChanged: (val) =>
                    setState(() => _carouselSearchQuery = val),
              ),
            ),
          ),
          _buildCarouselArrow(
              icon: Icons.chevron_left,
              onTap: () => _goToCarouselPage(_carouselPage + 1, total)),
          _buildCarouselArrow(
              icon: Icons.last_page,
              onTap: () => _goToCarouselPage(total - 1, total)),
        ],
      ),
    );
  }

  Widget _buildMatchPosterCarousel(MatchProvider matchProvider) {
    final String query = _carouselSearchQuery.trim().toLowerCase();
    List<MatchModel> pages = matchProvider.matches
        .where((m) => m.na7laPlayers.isNotEmpty || m.bluePlayers.isNotEmpty)
        .toList();
    if (query.isNotEmpty) {
      pages = pages
          .where((m) =>
      m.title.toLowerCase().contains(query) ||
          _formatMatchDate(m).toLowerCase().contains(query))
          .toList();
    }

    if (pages.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: _cardDecoration(AppColors.bluePrimary),
        child: Column(
          children: [
            _cardTopStrip(),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _buildCarouselToolbar(0),
                  const SizedBox(height: 20),
                  Icon(
                    query.isEmpty
                        ? Icons.sports_soccer_outlined
                        : Icons.search_off_rounded,
                    size: 42,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    query.isEmpty
                        ? 'لا توجد تشكيلة معروضة بعد.\nأنشئ تشكيلة الفريقين لمعاينتها هنا.'
                        : 'لا توجد نتائج مطابقة للبحث.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final int safeIndex =
    _carouselPage >= pages.length ? pages.length - 1 : _carouselPage;
    final MatchModel current = pages[safeIndex];

    final dt = current.createdAt;
    final dateStr = dt == null
        ? ''
        : '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

    return Container(
      width: double.infinity,
      decoration: _cardDecoration(AppColors.bluePrimary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTopStrip(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _buildCarouselToolbar(pages.length),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildTeamDotLabel(
                        'NA7LA', AppColors.na7laPrimary),
                    const SizedBox(width: 10),
                    _buildTeamDotLabel('BLUE', AppColors.bluePrimary),
                    const Spacer(),
                    Text(
                      '${safeIndex + 1} / ${pages.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                SizedBox(
                  height: 520,
                  child: PageView.builder(
                    controller: _carouselController,
                    itemCount: pages.length,
                    onPageChanged: (i) => setState(() => _carouselPage = i),
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: MatchPosterWidget(match: pages[i]),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: _buildTeamDotLabel(
                            'NA7LA', AppColors.na7laPrimary),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                            color: const Color(0xFFF59E0B), width: 2),
                      ),
                      child: Text(
                        '${current.na7laScore} - ${current.blueScore}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: _buildTeamDotLabel(
                            'BLUE', AppColors.bluePrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  dt == null ? current.time : '${current.time} • $dateStr',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.na7laPrimary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          disabledForegroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isGenerating
                            ? null
                            : () => _generateAndDownloadImage(current),
                        icon: const Icon(Icons.download,
                            color: Colors.white, size: 18),
                        label: const Text(
                          'تليشرجي التشكيلة',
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
                          disabledBackgroundColor: Colors.grey.shade300,
                          disabledForegroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isGenerating
                            ? null
                            : () => _generateAndShareImage(current),
                        icon:
                        const Icon(Icons.share, color: Colors.white, size: 18),
                        label: const Text(
                          'برتاجي التشكيلة',
                          style: TextStyle(color: Colors.white, fontSize: 12.5),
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
    );
  }

  Widget _buildValidationButton(int pendingCount) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.bluePrimary,
              side: BorderSide(
                  color: AppColors.bluePrimary.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => showMatchesValidationSheet(context),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text(
              'المباريات غير المنتهية',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
        if (pendingCount > 0)
          Positioned(
            top: -7,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 22),
              child: Text(
                '$pendingCount',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCreateFormationButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: Material(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _showCreationForm = !_showCreationForm),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.45), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.na7laPrimary.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(-3, 4),
                ),
                BoxShadow(
                  color: AppColors.bluePrimary.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(3, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_circle_outline_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Text(
                  _showCreationForm ? 'سايي التشكيلة مريقلة' : 'اطرز تشكيلة الفريقين',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  child: const Text(
                    'Na7la VS Blue',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreationHeaderCard(MatchProvider matchProvider) {
    return Container(
      decoration: _cardDecoration(AppColors.bluePrimary),
      child: Column(
        children: [
          _cardTopStrip(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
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
                                _syncAutoMatchTitle(
                                    matchProvider.matches.length);
                              });
                            },
                          )
                              : null,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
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
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SegmentedButton<int>(
                        segments: [
                          for (final size in _teamSizeOptions)
                            ButtonSegment(
                              value: size,
                              label: Text(
                                '$size',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                        selected: {_teamSize},
                        onSelectionChanged: (selection) =>
                            _setTeamSize(selection.first),
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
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
    );
  }

  Widget _buildScoreStepper({required bool isNa7la}) {
    final int value = isNa7la ? _na7laScore : _blueScore;
    final Color color =
    isNa7la ? AppColors.na7laPrimary : AppColors.blueDarkText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            icon: const Icon(Icons.remove, size: 18),
            color: color,
            onPressed: !_isCompleted
                ? null
                : () {
              setState(() {
                if (isNa7la) {
                  _na7laScore = (_na7laScore > 0) ? _na7laScore - 1 : 0;
                } else {
                  _blueScore = (_blueScore > 0) ? _blueScore - 1 : 0;
                }
              });
            },
          ),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            icon: const Icon(Icons.add, size: 18),
            color: color,
            onPressed: !_isCompleted
                ? null
                : () {
              setState(() {
                if (isNa7la) {
                  _na7laScore++;
                } else {
                  _blueScore++;
                }
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatusScoreCard() {
    final Color accent =
    _isCompleted ? const Color(0xFF22C55E) : const Color(0xFFF59E0B);

    return Container(
      decoration: _cardDecoration(AppColors.na7laPrimary),
      child: Column(
        children: [
          _cardTopStrip(),
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                      child: Text(_isCompleted ? 'منتهية' : 'غير منتهية'),
                    ),
                    Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: _isCompleted,
                        materialTapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFF22C55E),
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: Colors.grey.shade400,
                        onChanged: (val) {
                          setState(() {
                            _isCompleted = val;
                            if (!_isCompleted) {
                              _na7laScore = 0;
                              _blueScore = 0;
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _buildScoreStepper(isNa7la: true),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                ),
                _buildScoreStepper(isNa7la: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final matchProvider = context.watch<MatchProvider>();
    final isAdmin = auth.isAdmin;

    _syncAutoMatchTitle(matchProvider.matches.length);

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
              _buildSectionHeader(
                  'تشكيلات المباريات والنتائج', Icons.sports_soccer_outlined),
              _buildMatchPosterCarousel(matchProvider),
              if (isAdmin) ...[
                const SizedBox(height: 18),
                _buildValidationButton(matchProvider.pendingMatches.length),
                const SizedBox(height: 14),
                _buildCreateFormationButton(),
                if (_showCreationForm) ...[
                  const SizedBox(height: 14),
                  _buildCreationHeaderCard(matchProvider),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: GlossyButton(
                          topColor: AppColors.na7laDarkText,
                          bottomColor:
                          AppColors.na7laDarkText.withValues(alpha: 0.75),
                          onPressed: () => _openPlayerSelector(
                              'Na7la Team', _na7laSelected, AppColors.na7laDarkText),
                          icon: Icons.group,
                          label: 'Na7la (${_na7laSelected.length}/$_teamSize)',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GlossyButton(
                          topColor: AppColors.blueDarkText,
                          bottomColor:
                          AppColors.blueDarkText.withValues(alpha: 0.75),
                          onPressed: () => _openPlayerSelector(
                              'Blue Team', _blueSelected, AppColors.blueDarkText),
                          icon: Icons.group,
                          label: 'Blue (${_blueSelected.length}/$_teamSize)',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildStatusScoreCard(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GlossyButton(
                          topColor: const Color(0xFF22C55E),
                          bottomColor: const Color(0xFF166534),
                          icon: Icons.save_rounded,
                          label: 'حفظ المباراة',
                          onPressed:
                          (_na7laSelected.isEmpty && _blueSelected.isEmpty)
                              ? null
                              : _saveMatch,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlossyButton(
                          topColor: const Color(0xFFEF4444),
                          bottomColor: const Color(0xFF991B1B),
                          icon: Icons.close_rounded,
                          label: 'إلغاء',
                          onPressed: _cancelCreationForm,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}