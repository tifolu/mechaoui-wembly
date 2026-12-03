import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/match_model.dart';
import '../../providers/match_provider.dart';

Future<void> showMatchesValidationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => const _MatchesValidationContent(),
  );
}

class _MatchesValidationContent extends StatefulWidget {
  const _MatchesValidationContent();

  @override
  State<_MatchesValidationContent> createState() => _MatchesValidationContentState();
}

class _MatchesValidationContentState extends State<_MatchesValidationContent> {
  bool _onlyPending = true;

  String _formatMatchDate(MatchModel match) {
    final dt = match.createdAt;
    if (dt == null) return match.time;
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y • ${match.time}';
  }

  Future<void> _openScoreValidationDialog(BuildContext context, MatchModel match) async {
    int na7laScore = match.na7laScore;
    int blueScore = match.blueScore;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تأكيد المباراة وتسجيل النتيجة',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 4),
                Text(
                  match.title.isEmpty ? 'مقابلة' : match.title,
                  style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.normal),
                ),
              ],
            ),
            content: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Score Na7la
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Na7la',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.na7laPrimary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          color: AppColors.na7laPrimary,
                          onPressed: isSaving
                              ? null
                              : () => setDialogState(() {
                            if (na7laScore > 0) na7laScore--;
                          }),
                        ),
                        Text(
                          '$na7laScore',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.na7laPrimary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          color: AppColors.na7laPrimary,
                          onPressed: isSaving
                              ? null
                              : () => setDialogState(() => na7laScore++),
                        ),
                      ],
                    ),
                  ],
                ),
                const Text(
                  'VS',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                // Score Blue
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Blue',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.blueDarkText,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          color: AppColors.bluePrimary,
                          onPressed: isSaving
                              ? null
                              : () => setDialogState(() {
                            if (blueScore > 0) blueScore--;
                          }),
                        ),
                        Text(
                          '$blueScore',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.blueDarkText,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          color: AppColors.bluePrimary,
                          onPressed: isSaving
                              ? null
                              : () => setDialogState(() => blueScore++),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                  setDialogState(() => isSaving = true);
                  try {
                    await context.read<MatchProvider>().validateMatchScore(
                      matchId: match.id,
                      na7laScore: na7laScore,
                      blueScore: blueScore,
                    );
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم تأكيد المباراة وتسجيل النتيجة ($na7laScore - $blueScore)',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (dialogContext.mounted) {
                      setDialogState(() => isSaving = false);
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text('خطأ أثناء التأكيد : $e')),
                      );
                    }
                  }
                },
                child: isSaving
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
                    : const Text('تأكيد وحفظ النتيجة', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchProvider = context.watch<MatchProvider>();
    final allMatches = matchProvider.matches;
    final filteredMatches =
    _onlyPending ? allMatches.where((m) => !m.isCompleted).toList() : allMatches;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          left: 16,
          right: 16,
          top: 18,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'قائمة المباريات وتأكيد النتائج',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ChoiceChip(
                    label: Text('غير منتهية (${matchProvider.pendingMatches.length})'),
                    selected: _onlyPending,
                    selectedColor: Colors.orange.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _onlyPending = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('الكل (${allMatches.length})'),
                    selected: !_onlyPending,
                    selectedColor: AppColors.bluePrimary.withValues(alpha: 0.2),
                    onSelected: (_) => setState(() => _onlyPending = false),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: matchProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredMatches.isEmpty
                    ? Center(
                  child: Text(
                    _onlyPending
                        ? 'لا توجد مباريات غير منتهية حالياً.'
                        : 'لا توجد مباريات مسجلة.',
                    style: const TextStyle(color: Colors.grey),
                  ),
                )
                    : ListView.separated(
                  itemCount: filteredMatches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final match = filteredMatches[index];
                    final statusColor =
                    match.isCompleted ? Colors.green.shade700 : Colors.orange.shade800;
                    final statusText = match.isCompleted ? 'منتهية' : 'غير منتهية';

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        statusText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatMatchDate(match),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  match.title.isEmpty ? 'مقابلة' : match.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'النتيجة: Na7la ${match.na7laScore} - ${match.blueScore} Blue',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: match.isCompleted
                                  ? AppColors.bluePrimary
                                  : Colors.green.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                _openScoreValidationDialog(context, match),
                            icon: Icon(
                              match.isCompleted ? Icons.edit : Icons.check_circle,
                              size: 16,
                            ),
                            label: Text(
                              match.isCompleted ? 'تعديل' : 'تأكيد',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}