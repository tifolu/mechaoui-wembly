import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../widgets/app_menu_button.dart';

class MatchResultItem {
  final String id;
  final String title;
  final String teamAWinner; // 'na7la', 'blue', 'draw'
  final int scoreNa7la;
  final int scoreBlue;
  final DateTime dateTime;
  final List<String> na7laPlayers;
  final List<String> bluePlayers;
  final String notes;

  MatchResultItem({
    required this.id,
    this.title = '',
    required this.teamAWinner,
    required this.scoreNa7la,
    required this.scoreBlue,
    required this.dateTime,
    required this.na7laPlayers,
    required this.bluePlayers,
    required this.notes,
  });

  factory MatchResultItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    Timestamp? timestamp = data['createdAt'] as Timestamp?;
    DateTime dt = timestamp?.toDate() ?? DateTime.now();

    // Lecture unifiée : priorité à 'na7laScore'/'blueScore', avec repli sur 'scoreNa7la'/'scoreBlue'
    final int sNa7la = (data['na7laScore'] ?? data['scoreNa7la'] ?? 0) as int;
    final int sBlue = (data['blueScore'] ?? data['scoreBlue'] ?? 0) as int;

    // Déduction automatique du vainqueur si le champ 'teamAWinner' est absent
    String winner = data['teamAWinner'] ?? '';
    if (winner.isEmpty) {
      if (sNa7la > sBlue) {
        winner = 'na7la';
      } else if (sBlue > sNa7la) {
        winner = 'blue';
      } else {
        winner = 'draw';
      }
    }

    return MatchResultItem(
      id: doc.id,
      title: data['title'] ?? '',
      teamAWinner: winner,
      scoreNa7la: sNa7la,
      scoreBlue: sBlue,
      dateTime: dt,
      na7laPlayers: List<String>.from(data['na7laPlayers'] ?? []),
      bluePlayers: List<String>.from(data['bluePlayers'] ?? []),
      notes: data['notes'] ?? '',
    );
  }
}

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFB45309);
  static const Color _navy = Color(0xFF0F172A);

  String _selectedMonthYearFilter = 'all';

  final CollectionReference _matchesCollection =
  FirebaseFirestore.instance.collection('matches');

  // ------------------------------------------------------------------
  // Helpers design
  // ------------------------------------------------------------------
  Color _winnerAccent(MatchResultItem match) {
    if (match.teamAWinner == 'na7la') return AppColors.na7laPrimary;
    if (match.teamAWinner == 'blue') return AppColors.bluePrimary;
    return Colors.grey.shade500;
  }

  Widget _buildHaloDot(Color color) {
    return Container(
      width: 16,
      height: 16,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }

  Widget _buildTeamLabel(String name, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHaloDot(color),
        const SizedBox(width: 6),
        Text(
          name,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildScorePill(int scoreNa7la, int scoreBlue,
      {double fontSize = 18, double hPadding = 18}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: 8),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        '$scoreNa7la - $scoreBlue',
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildWinnerChip(MatchResultItem match) {
    final Color accent = _winnerAccent(match);
    final bool isDraw = match.teamAWinner == 'draw';
    final String label = match.teamAWinner == 'na7la'
        ? 'فوز Na7la Team'
        : match.teamAWinner == 'blue'
        ? 'فوز Blue Team'
        : 'تعادل';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDraw ? Icons.handshake_rounded : Icons.emoji_events_rounded,
            size: 13,
            color: accent,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip(DateTime dt) {
    final String formatted =
        '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 11, color: _goldDark),
          const SizedBox(width: 4),
          Text(
            formatted,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _goldDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: _navy,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Dialog d'ajout (admin)
  // ------------------------------------------------------------------
  void _showAddMatchDialog(BuildContext context) {
    final scoreNa7laCtrl = TextEditingController(text: '0');
    final scoreBlueCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();

    final na7laPlayersCtrl = TextEditingController();
    final bluePlayersCtrl = TextEditingController();

    // Ferme le dialog puis libère les contrôleurs une fois la transition terminée
    void closeDialog(BuildContext ctx) {
      final route = ModalRoute.of(ctx);
      Navigator.pop(ctx);
      route?.completed.then((_) {
        scoreNa7laCtrl.dispose();
        scoreBlueCtrl.dispose();
        na7laPlayersCtrl.dispose();
        bluePlayersCtrl.dispose();
        notesCtrl.dispose();
      });
    }

    InputDecoration teamInputDecoration({
      required String label,
      required Color accent,
      required IconData icon,
    }) {
      return InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: accent, size: 20),
        filled: true,
        fillColor: accent.withValues(alpha: 0.04),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.22)),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
      );
    }

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.na7laPrimary,
                  AppColors.primaryHeader,
                  AppColors.bluePrimary,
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
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(Icons.sports_soccer,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'تسجيل نتيجة وتشكيلة جديدة',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),

                  // Scoreboard sportif : Na7la VS Blue
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColors.na7laPrimary
                                .withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.na7laPrimary
                                  .withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.shield,
                                      size: 15, color: AppColors.na7laPrimary),
                                  SizedBox(width: 5),
                                  Text(
                                    'Na7la',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.na7laPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: scoreNa7laCtrl,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.na7laPrimary,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // VS doré
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _gold.withValues(alpha: 0.4)),
                        ),
                        child: const Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: _goldDark,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 8),
                          decoration: BoxDecoration(
                            color:
                            AppColors.bluePrimary.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.bluePrimary
                                  .withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.shield,
                                      size: 15, color: AppColors.bluePrimary),
                                  SizedBox(width: 5),
                                  Text(
                                    'Blue',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.bluePrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: scoreBlueCtrl,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.blueDarkText,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Compositions des équipes
                  TextField(
                    controller: na7laPlayersCtrl,
                    maxLines: 2,
                    decoration: teamInputDecoration(
                      label: 'تشكيلة Na7la (افصل بفاصلة)',
                      accent: AppColors.na7laPrimary,
                      icon: Icons.groups_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bluePlayersCtrl,
                    maxLines: 2,
                    decoration: teamInputDecoration(
                      label: 'تشكيلة Blue (افصل بفاصلة)',
                      accent: AppColors.bluePrimary,
                      icon: Icons.groups_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Notes
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: 'ملاحظات إضافية',
                      prefixIcon: const Icon(Icons.sticky_note_2_outlined,
                          color: Colors.grey, size: 20),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppColors.primaryHeader, width: 1.8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      border:
                      OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            Row(
              children: [
                // Cancel (largeur égale)
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => closeDialog(ctx),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text(
                      'إلغاء',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Bouton d'enregistrement aux couleurs du club (dégradé sportif)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.na7laPrimary,
                          AppColors.primaryHeader,
                          AppColors.bluePrimary,
                        ],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryHeader.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final sNa7la = int.tryParse(scoreNa7laCtrl.text) ?? 0;
                        final sBlue = int.tryParse(scoreBlueCtrl.text) ?? 0;

                        String winner = 'draw';
                        if (sNa7la > sBlue) {
                          winner = 'na7la';
                        } else if (sBlue > sNa7la) {
                          winner = 'blue';
                        }

                        final na7laList = na7laPlayersCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();

                        final blueList = bluePlayersCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();

                        final now = DateTime.now();
                        final formattedTime =
                            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

                        try {
                          await _matchesCollection.add({
                            'title': 'مقابلة ودية',
                            'time': formattedTime,
                            'na7laScore': sNa7la,
                            'blueScore': sBlue,
                            'teamAWinner': winner,
                            'na7laPlayers': na7laList,
                            'bluePlayers': blueList,
                            'notes': notesCtrl.text.trim(),
                            'isCompleted': true,
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Erreur lors de l\'enregistrement : $e')),
                            );
                          }
                          return;
                        }

                        if (ctx.mounted) closeDialog(ctx);
                      },
                      icon: const Icon(Icons.save_rounded,
                          color: Colors.white, size: 18),
                      label: const Text(
                        'حفظ المباراة',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Fiche détaillée du match
  // ------------------------------------------------------------------
  void _showMatchDetailModal(BuildContext context, MatchResultItem match) {
    final Color accent = _winnerAccent(match);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.75,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Bandeau dégradé sportif
                  Container(
                    height: 4,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.na7laPrimary, AppColors.bluePrimary],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ---- En-tête ----
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.85),
                                    accent.withValues(alpha: 0.55),
                                  ],
                                ),
                              ),
                              child: const Icon(Icons.emoji_events_rounded,
                                  color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                match.title.isNotEmpty
                                    ? match.title
                                    : 'تفاصيل مباراة الديربي',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: _navy,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ---- Scoreboard géant ----
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildTeamLabel('NA7LA', AppColors.na7laPrimary),
                            const SizedBox(width: 12),
                            _buildScorePill(match.scoreNa7la, match.scoreBlue,
                                fontSize: 24, hPadding: 24),
                            const SizedBox(width: 12),
                            _buildTeamLabel('BLUE', AppColors.bluePrimary),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ---- Date / heure ----
                        Center(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (match.dateTime != DateTime.now())
                                _buildDateChip(match.dateTime),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _gold.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: _gold.withValues(alpha: 0.35)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.access_time_rounded,
                                        size: 11, color: _goldDark),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${match.dateTime.hour.toString().padLeft(2, '0')}:${match.dateTime.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _goldDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _buildWinnerChip(match),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),

                  // ---- Titre section joueurs ----
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildHaloDot(AppColors.na7laPrimary),
                        const SizedBox(width: 6),
                        _buildHaloDot(AppColors.bluePrimary),
                        const SizedBox(width: 8),
                        const Text(
                          'تشكيلة الفريقين :',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ---- Colonnes de joueurs ----
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child:
                            _buildTeamPlayersColumn(
                              header: 'تشكيلة Na7la',
                              players: match.na7laPlayers,
                              accent: AppColors.na7laPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child:
                            _buildTeamPlayersColumn(
                              header: 'تشكيلة Blue',
                              players: match.bluePlayers,
                              accent: AppColors.bluePrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ---- Notes ----
                  if (match.notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.sticky_note_2_outlined,
                                size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                match.notes,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildTeamPlayersColumn({
    required String header,
    required List<String> players,
    required Color accent,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(13),
                topRight: Radius.circular(13),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.groups_rounded, size: 15, color: accent),
                const SizedBox(width: 6),
                Text(
                  header,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                    color: accent,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${players.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: players.isEmpty
                ? Center(
              child: Text(
                'لا يوجد لاعبون',
                style: TextStyle(
                    fontSize: 11.5, color: Colors.grey.shade500),
              ),
            )
                : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: players.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.15),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          players[i],
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: _navy,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Build
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          leading: const AppMenuButton(),
          title: const Text(
            'سجل النتائج والمباريات',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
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
        body: Column(
          children: [
            // Barre de filtre stylisée et élégante
            StreamBuilder<QuerySnapshot>(
              stream: _matchesCollection.snapshots(),
              builder: (context, snapshot) {
                List<String> availableMonths = ['all'];
                if (snapshot.hasData) {
                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    Timestamp? ts = data['createdAt'] as Timestamp?;
                    if (ts != null) {
                      DateTime dt = ts.toDate();
                      String monthYear =
                          '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
                      if (!availableMonths.contains(monthYear)) {
                        availableMonths.add(monthYear);
                      }
                    }
                  }
                }

                return Container(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _buildHaloDot(AppColors.bluePrimary),
                          const SizedBox(width: 8),
                          const Text(
                            'تصفية حسب الشهر/السنة:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.navy),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.bluePrimary
                                  .withValues(alpha: 0.25)),
                        ),
                        child: DropdownButton<String>(
                          value: availableMonths
                              .contains(_selectedMonthYearFilter)
                              ? _selectedMonthYearFilter
                              : 'all',
                          underline: const SizedBox(),
                          icon: const Icon(Icons.expand_more_rounded,
                              size: 18, color: AppColors.bluePrimary),
                          items: availableMonths.map((m) {
                            return DropdownMenuItem(
                              value: m,
                              child: Text(
                                m == 'all' ? 'جميع التواريخ' : m,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(
                                      () => _selectedMonthYearFilter = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            // Statistiques + liste des matchs
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _matchesCollection
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.bluePrimary),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sports_soccer_rounded,
                              size: 52, color: Colors.grey.shade300),
                          const SizedBox(height: 10),
                          const Text(
                            'لا توجد مباريات مسجلة حتى الآن.',
                            style:
                            TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                    );
                  }

                  final allMatches = snapshot.data!.docs
                      .map((doc) => MatchResultItem.fromFirestore(doc))
                      .toList();

                  // Statistiques calculées sur tous les matchs
                  final int na7laWins = allMatches
                      .where((m) => m.teamAWinner == 'na7la')
                      .length;
                  final int blueWins = allMatches
                      .where((m) => m.teamAWinner == 'blue')
                      .length;
                  final int draws = allMatches
                      .where((m) => m.teamAWinner == 'draw')
                      .length;

                  final matches = allMatches.where((match) {
                    if (_selectedMonthYearFilter == 'all') return true;
                    String matchMY =
                        '${match.dateTime.month.toString().padLeft(2, '0')}/${match.dateTime.year}';
                    return matchMY == _selectedMonthYearFilter;
                  }).toList();

                  return Column(
                    children: [
                      // ---- Bandeau de statistiques ----
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            _buildStatCard(
                              icon: Icons.sports_soccer_rounded,
                              value: '${allMatches.length}',
                              label: 'مباريات',
                              color: AppColors.primaryHeader,
                            ),
                            const SizedBox(width: 8),
                            _buildStatCard(
                              icon: Icons.emoji_events_rounded,
                              value: '$na7laWins',
                              label: 'فوز نحلة',
                              color: AppColors.na7laPrimary,
                            ),
                            const SizedBox(width: 8),
                            _buildStatCard(
                              icon: Icons.emoji_events_rounded,
                              value: '$blueWins',
                              label: 'فوز بلو',
                              color: AppColors.bluePrimary,
                            ),
                            const SizedBox(width: 8),
                            _buildStatCard(
                              icon: Icons.handshake_rounded,
                              value: '$draws',
                              label: 'تعادل',
                              color: Colors.grey.shade600,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // ---- Liste des matchs ----
                      Expanded(
                        child: matches.isEmpty
                            ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.event_busy_rounded,
                                  size: 44,
                                  color: Colors.grey.shade300),
                              const SizedBox(height: 10),
                              const Text(
                                'لا توجد مباريات في الفترة المحددة.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                            : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                              12, 0, 12, 12),
                          itemCount: matches.length,
                          itemBuilder: (context, index) {
                            final match = matches[index];
                            final Color accent =
                            _winnerAccent(match);

                            return InkWell(
                              onTap: () => _showMatchDetailModal(
                                  context, match),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                margin:
                                const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                  BorderRadius.circular(18),
                                  border: Border.all(
                                    color:
                                    accent.withValues(alpha: 0.30),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent
                                          .withValues(alpha: 0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  BorderRadius.circular(18),
                                  child: Column(
                                    children: [
                                      // Bandeau coloré selon le vainqueur
                                      Container(
                                        height: 4,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              AppColors
                                                  .na7laPrimary,
                                              AppColors
                                                  .bluePrimary,
                                            ],
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding:
                                        const EdgeInsets.all(
                                            14),
                                        child: Column(
                                          children: [
                                            // Ligne 1 : équipes + score
                                            Row(
                                              mainAxisAlignment:
                                              MainAxisAlignment
                                                  .center,
                                              children: [
                                                _buildTeamLabel(
                                                    'NA7LA',
                                                    AppColors
                                                        .na7laPrimary),
                                                const SizedBox(
                                                    width: 10),
                                                _buildScorePill(
                                                    match
                                                        .scoreNa7la,
                                                    match
                                                        .scoreBlue),
                                                const SizedBox(
                                                    width: 10),
                                                _buildTeamLabel(
                                                    'BLUE',
                                                    AppColors
                                                        .bluePrimary),
                                              ],
                                            ),
                                            const SizedBox(
                                                height: 10),
                                            // Ligne 2 : vainqueur + date
                                            Row(
                                              children: [
                                                _buildWinnerChip(
                                                    match),
                                                const Spacer(),
                                                _buildDateChip(match
                                                    .dateTime),
                                                const SizedBox(
                                                    width: 6),
                                                Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  size: 13,
                                                  color: Colors
                                                      .grey.shade400,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        // Bouton flottant réservé aux administrateurs (masqué pour les autres)
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
          onPressed: () => _showAddMatchDialog(context),
          backgroundColor: AppColors.primaryHeader,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('مباراة جديدة',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold)),
        )
            : null,
      ),
    );
  }
}