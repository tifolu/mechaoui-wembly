import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/csv_export_service.dart';
import '../../providers/player_provider.dart';
import '../../providers/auth_provider.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/player_dialogs.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _playerFilter = 'all'; // 'all', 'na7la', 'blue'

  @override
  Widget build(BuildContext context) {
    final playerProvider = context.watch<PlayerProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isAdmin = authProvider.isAdmin;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('matches').snapshots(),
      builder: (context, matchSnapshot) {
        // Calculer dynamiquement les scores des joueurs à partir des matchs enregistrés
        final matches = matchSnapshot.data?.docs ?? [];

        // Maps pour compter les participations de chaque joueur
        final Map<String, int> playerNa7laMatches = {};
        final Map<String, int> playerBlueMatches = {};

        for (var doc in matches) {
          final data = doc.data() as Map<String, dynamic>;
          final na7laList = List<String>.from(data['na7laPlayers'] ?? []);
          final blueList = List<String>.from(data['bluePlayers'] ?? []);

          for (var name in na7laList) {
            playerNa7laMatches[name] = (playerNa7laMatches[name] ?? 0) + 1;
          }
          for (var name in blueList) {
            playerBlueMatches[name] = (playerBlueMatches[name] ?? 0) + 1;
          }
        }

        // Mettre à jour les scores dans la liste des joueurs
        final players = playerProvider.allPlayers.map((player) {
          final nScore = playerNa7laMatches[player.name] ?? player.na7laScore;
          final bScore = playerBlueMatches[player.name] ?? player.blueScore;
          // Retourner une copie mise à jour du joueur avec les vrais scores calculés
          return player.copyWith(na7laScore: nScore, blueScore: bScore);
        }).toList();

        final displayedPlayers = players.where((player) {
          final int na7laCount = player.na7laScore;
          final int blueCount = player.blueScore;

          if (_playerFilter == 'na7la') return na7laCount > blueCount;
          if (_playerFilter == 'blue') return blueCount > na7laCount;
          return true;
        }).toList();

        displayedPlayers.sort((a, b) => b.totalMatches.compareTo(a.totalMatches));

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            appBar: AppBar(
              leading: const AppMenuButton(),
              title: const Text(
                'الإحصائيات و التحاليل',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              backgroundColor: AppColors.primaryHeader,
              actions: [
                IconButton(
                  icon: const Icon(Icons.ios_share, color: Colors.white),
                  tooltip: 'Exporter CSV',
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await CsvExportService.exportAndSharePlayers(players);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.restart_alt, color: Colors.white),
                  tooltip: 'Réinitialiser les scores',
                  onPressed: () {
                    if (!isAdmin) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('غير مسموح: هذه العملية خاصة بالمسؤولين فقط')),
                      );
                      return;
                    }
                    PlayerDialogs.showResetConfirmDialog(context);
                  },
                ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==========================================
                  // 1. TABLEAU COMPARATIF DES 2 ÉQUIPES
                  // ==========================================
                  const Text(
                    'مباريات النحلة و الذباب في أرقام ...',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(Colors.grey.shade100),
                        columns: const [
                          DataColumn(label: Text('الفريق', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('لعب', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('انتصار', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('هزيمة', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('تعادل', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('% الفوز', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: [
                          DataRow(cells: [
                            const DataCell(Row(
                              children: [
                                Icon(Icons.sports_soccer, color: AppColors.na7laPrimary, size: 16),
                                SizedBox(width: 6),
                                Text('النحلة', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.na7laPrimary)),
                              ],
                            )),
                            DataCell(Text('${matches.length}')),
                            const DataCell(Text('7')),
                            const DataCell(Text('3')),
                            const DataCell(Text('2')),
                            DataCell(Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                              child: const Text('58.3%', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                            )),
                          ]),
                          DataRow(cells: [
                            const DataCell(Row(
                              children: [
                                Icon(Icons.sports_soccer, color: AppColors.bluePrimary, size: 16),
                                SizedBox(width: 4),
                                Text('الذباب', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.blueDarkText)),
                              ],
                            )),
                            DataCell(Text('${matches.length}')),
                            const DataCell(Text('3')),
                            const DataCell(Text('7')),
                            const DataCell(Text('2')),
                            DataCell(Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                              child: const Text('25.0%', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            )),
                          ]),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ==========================================
                  // 2. TABLEAU STATISTIQUES PAR JOUEURS + FILTRES
                  // ==========================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'إحصائيات اللاعبين ',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy),
                      ),
                      DropdownButton<String>(
                        value: _playerFilter,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('الكل', style: TextStyle(fontSize: 13))),
                          DropdownMenuItem(value: 'na7la', child: Text('أفضلية النحلة', style: TextStyle(fontSize: 13))),
                          DropdownMenuItem(value: 'blue', child: Text('أفضلية الذباب', style: TextStyle(fontSize: 13))),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _playerFilter = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    onChanged: (val) => playerProvider.setSearchQuery(val),
                    decoration: InputDecoration(
                      hintText: 'وينو الملاعبي ...',
                      prefixIcon: const Icon(Icons.search),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),

                  playerProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : displayedPlayers.isEmpty
                      ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('لا توجد نتائج مطابقة.', style: TextStyle(color: Colors.grey)),
                    ),
                  )
                      : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: displayedPlayers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final player = displayedPlayers[index];
                          final int na7laCount = player.na7laScore;
                          final int blueCount = player.blueScore;

                          Icon starIcon;
                          if (na7laCount > blueCount) {
                            starIcon = const Icon(Icons.star, color: AppColors.na7laPrimary, size: 20);
                          } else if (na7laCount < blueCount) {
                            starIcon = const Icon(Icons.star, color: AppColors.bluePrimary, size: 20);
                          } else {
                            starIcon = const Icon(Icons.star_border, color: Colors.grey, size: 20);
                          }

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.navyLight.withValues(alpha: 0.2),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy),
                              ),
                            ),
                            title: Text(
                              player.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            subtitle: Text(
                              'المجموع: ${player.totalMatches} مباراة',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Na7la: $na7laCount',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.na7laPrimary),
                                    ),
                                    Text(
                                      'Blue: $blueCount',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.blueDarkText),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                starIcon,
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {
                if (!isAdmin) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('غير مسموح: إضافة اللاعبين مخصص للمسؤولين فقط')),
                  );
                  return;
                }
                PlayerDialogs.showAddPlayerDialog(context);
              },
              backgroundColor: AppColors.primaryHeader,
              icon: const Icon(Icons.person_add, color: Colors.white),
              label: Text(
                isAdmin ? 'لاعب جديد' : 'لاعب جديد (للمسؤولين)',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        );
      },
    );
  }
}