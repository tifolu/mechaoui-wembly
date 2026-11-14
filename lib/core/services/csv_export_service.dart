import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/models/player_model.dart';

class CsvExportService {
  static Future<void> exportAndSharePlayers(List<Player> players) async {
    List<List<dynamic>> rows = [
      ['Joueur', 'Na7la Team', 'Blue Team', 'Gagnés', 'Perdus', 'Nuls', 'Total Matchs']
    ];

    for (var p in players) {
      rows.add([
        p.name,
        p.na7laScore,
        p.blueScore,
        p.won,
        p.lost,
        p.draws,
        p.totalMatches,
      ]);
    }

    // Conversion en texte CSV avec l'API moderne du package csv
    String csvData = '\uFEFF${csv.encode(rows)}';

    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/Statistiques_Matchs_Na7la_Blue.csv';
    final file = File(path);
    await file.writeAsString(csvData);

    // Partage natif avec l'API moderne SharePlus
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path)],
        text: 'Statistiques à jour des matchs Na7la vs Blue',
      ),
    );
  }
}