import 'match_model.dart';

/// Statistiques d'une équipe, calculées à partir des matchs terminés.
class TeamStats {
  final int played;
  final int wins;
  final int losses;
  final int draws;
  final int goalsFor;
  final int goalsAgainst;

  /// Derniers résultats, du plus récent au plus ancien : 'W' (victoire), 'L' (défaite), 'D' (nul)
  final List<String> form;

  const TeamStats({
    this.played = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
    this.form = const [],
  });

  double get winRate => played == 0 ? 0 : wins * 100 / played;
  int get goalDiff => goalsFor - goalsAgainst;

  /// [matches] doit être trié du plus récent au plus ancien.
  factory TeamStats.fromMatches(Iterable<MatchModel> matches, {required bool isNa7la}) {
    var wins = 0, losses = 0, draws = 0, goalsFor = 0, goalsAgainst = 0;
    final form = <String>[];

    for (final m in matches) {
      final mine = isNa7la ? m.na7laScore : m.blueScore;
      final theirs = isNa7la ? m.blueScore : m.na7laScore;
      goalsFor += mine;
      goalsAgainst += theirs;

      final String result;
      if (mine > theirs) {
        wins++;
        result = 'W';
      } else if (mine < theirs) {
        losses++;
        result = 'L';
      } else {
        draws++;
        result = 'D';
      }
      if (form.length < 5) form.add(result);
    }

    return TeamStats(
      played: wins + losses + draws,
      wins: wins,
      losses: losses,
      draws: draws,
      goalsFor: goalsFor,
      goalsAgainst: goalsAgainst,
      form: form,
    );
  }
}
