import 'package:flutter/material.dart';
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
  String _selectedMonthYearFilter = 'all';

  final CollectionReference _matchesCollection =
  FirebaseFirestore.instance.collection('matches');

  void _showAddMatchDialog(BuildContext context) {
    final scoreNa7laCtrl = TextEditingController(text: '0');
    final scoreBlueCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();

    final na7laPlayersCtrl = TextEditingController();
    final bluePlayersCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'تسجيل نتيجة وتشكيلة جديدة',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: scoreNa7laCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'أهداف Na7la',
                          prefixIcon: const Icon(Icons.sports_soccer, color: AppColors.na7laPrimary),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: scoreBlueCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'أهداف Blue',
                          prefixIcon: const Icon(Icons.sports_soccer, color: AppColors.bluePrimary),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: na7laPlayersCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'تشكيلة Na7la (افصل بفاصلة)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bluePlayersCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'تشكيلة Blue (افصل بفاصلة)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(
                    labelText: 'ملاحظات إضافية',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primaryHeader),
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

                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ المباراة'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMatchDetailModal(BuildContext context, MatchResultItem match) {
    String formattedDate =
        '${match.dateTime.day.toString().padLeft(2, '0')}/${match.dateTime.month.toString().padLeft(2, '0')}/${match.dateTime.year}';
    String formattedTime =
        '${match.dateTime.hour.toString().padLeft(2, '0')}:${match.dateTime.minute.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      match.title.isNotEmpty ? match.title : 'تفاصيل مباراة الديربي',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today, size: 15, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Text('التاريخ: $formattedDate', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(width: 20),
                    Icon(Icons.access_time, size: 15, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Text('الوقت: $formattedTime', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      const Text('Na7la Team', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.na7laPrimary, fontSize: 16)),
                      Text('${match.scoreNa7la}  -  ${match.scoreBlue}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                      const Text('Blue Team', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.bluePrimary, fontSize: 16)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('تشكيلة الفريقين :', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.na7laPrimary.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.na7laPrimary.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Na7la Players', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.na7laPrimary)),
                              const Divider(),
                              Expanded(
                                child: ListView.builder(
                                  itemCount: match.na7laPlayers.length,
                                  itemBuilder: (_, i) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Text('${i + 1}. ${match.na7laPlayers[i]}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.bluePrimary.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.bluePrimary.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Blue Players', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.bluePrimary)),
                              const Divider(),
                              Expanded(
                                child: ListView.builder(
                                  itemCount: match.bluePlayers.length,
                                  itemBuilder: (_, i) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Text('${i + 1}. ${match.bluePlayers[i]}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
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
                if (match.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('ملاحظات: ${match.notes}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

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
                      String monthYear = '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
                      if (!availableMonths.contains(monthYear)) {
                        availableMonths.add(monthYear);
                      }
                    }
                  }
                }

                return Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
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
                      const Row(
                        children: [
                          Icon(Icons.filter_list_rounded, size: 18, color: AppColors.navy),
                          SizedBox(width: 8),
                          Text(
                            'تصفية حسب الشهر/السنة:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.navy),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButton<String>(
                          value: availableMonths.contains(_selectedMonthYearFilter)
                              ? _selectedMonthYearFilter
                              : 'all',
                          underline: const SizedBox(),
                          items: availableMonths.map((m) {
                            return DropdownMenuItem(
                              value: m,
                              child: Text(
                                m == 'all' ? 'جميع التواريخ' : m,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedMonthYearFilter = val);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            // Liste des matchs avec design épuré
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _matchesCollection.orderBy('createdAt', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد مباريات مسجلة حتى الآن.',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    );
                  }

                  final matches = snapshot.data!.docs
                      .map((doc) => MatchResultItem.fromFirestore(doc))
                      .where((match) {
                    if (_selectedMonthYearFilter == 'all') return true;
                    String matchMY =
                        '${match.dateTime.month.toString().padLeft(2, '0')}/${match.dateTime.year}';
                    return matchMY == _selectedMonthYearFilter;
                  }).toList();

                  if (matches.isEmpty) {
                    return const Center(
                      child: Text('لا توجد مباريات في الفترة المحددة.', style: TextStyle(color: Colors.grey)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final match = matches[index];
                      String formattedDate =
                          '${match.dateTime.day.toString().padLeft(2, '0')}/${match.dateTime.month.toString().padLeft(2, '0')}/${match.dateTime.year}';

                      Color cardBgColor;
                      Color borderColor;
                      Color textColor;
                      String winnerText;

                      if (match.teamAWinner == 'na7la') {
                        cardBgColor = AppColors.na7laPrimary.withValues(alpha: 0.10);
                        borderColor = AppColors.na7laPrimary.withValues(alpha: 0.35);
                        textColor = AppColors.na7laPrimary;
                        winnerText = 'فوز Na7la Team';
                      } else if (match.teamAWinner == 'blue') {
                        cardBgColor = AppColors.bluePrimary.withValues(alpha: 0.10);
                        borderColor = AppColors.bluePrimary.withValues(alpha: 0.35);
                        textColor = AppColors.bluePrimary;
                        winnerText = 'فوز Blue Team';
                      } else {
                        cardBgColor = Colors.white;
                        borderColor = Colors.grey.shade300;
                        textColor = Colors.grey.shade700;
                        winnerText = 'تعادل';
                      }

                      return InkWell(
                        onTap: () => _showMatchDetailModal(context, match),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBgColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formattedDate,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: textColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      winnerText,
                                      style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Text('Na7la', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.na7laPrimary, fontSize: 13)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.05),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      '${match.scoreNa7la} - ${match.scoreBlue}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Blue', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.bluePrimary, fontSize: 13)),
                                ],
                              ),
                              const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        // Bouton flottant réservé aux administrateurs
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
          onPressed: () => _showAddMatchDialog(context),
          backgroundColor: AppColors.primaryHeader,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('مباراة جديدة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        )
            : FloatingActionButton.extended(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('غير مسموح: إضافة المباريات مخصص للمسؤولين فقط')),
            );
          },
          backgroundColor: Colors.grey,
          icon: const Icon(Icons.lock, color: Colors.white),
          label: const Text('مباراة جديدة (للمسؤولين)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}