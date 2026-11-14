import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:na7la_vs_blue/core/navigation/app_navigation.dart';
import 'package:na7la_vs_blue/data/models/match_model.dart';
import 'package:na7la_vs_blue/data/models/player_model.dart';
import 'package:na7la_vs_blue/data/models/team_stats.dart';
import 'package:na7la_vs_blue/main.dart';
import 'package:na7la_vs_blue/presentation/screens/news_screen.dart';
import 'package:na7la_vs_blue/presentation/screens/welcome_screen.dart';
import 'package:na7la_vs_blue/presentation/widgets/app_bottom_bar.dart';
import 'package:na7la_vs_blue/presentation/widgets/teams_comparison_table.dart';
import 'package:na7la_vs_blue/providers/match_provider.dart';
import 'package:na7la_vs_blue/providers/player_provider.dart';

/// Faux providers : `implements` n'exécute pas le constructeur des vrais providers,
/// donc Firestore n'est jamais appelé (pas besoin de Firebase.initializeApp).
class FakePlayerProvider extends ChangeNotifier implements PlayerProvider {
  final List<Player> players;
  FakePlayerProvider([this.players = const []]);

  @override
  List<Player> get allPlayers => players;

  @override
  bool get isLoading => false;

  @override
  List<Player> get filteredAndSortedPlayers => players;

  @override
  SortOption get currentSort => SortOption.nameAsc;

  @override
  String get searchQuery => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeMatchProvider extends ChangeNotifier implements MatchProvider {
  @override
  List<MatchModel> get matches => [];

  @override
  List<MatchModel> get completedMatches => [];

  @override
  bool get isLoading => false;

  @override
  TeamStats get na7laStats => const TeamStats(played: 4, wins: 3, losses: 1);

  @override
  TeamStats get blueStats => const TeamStats(played: 4, wins: 1, losses: 3);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpApp(
    WidgetTester tester, {
      List<Player> players = const [],
    }) async {
  // Grand écran de test : tout l'écran d'accueil est visible sans défilement
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<PlayerProvider>.value(value: FakePlayerProvider(players)),
        ChangeNotifierProvider<MatchProvider>.value(value: FakeMatchProvider()),
      ],
      child: const MaterialApp(home: MainNavigationScreen()),
    ),
  );
  await tester.pump();
}

Finder _inBottomBar(String text) =>
    find.descendant(of: find.byType(AppBottomBar), matching: find.text(text));

Finder _inWelcome(String text) =>
    find.descendant(of: find.byType(WelcomeScreen), matching: find.text(text));

void main() {
  setUp(() {
    AppNavigation.tabIndex.value = AppNavigation.home;
  });

  testWidgets("L'application démarre sur la page الاستقبال avec 4 boutons", (tester) async {
    await _pumpApp(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    for (final label in ['المباريات', 'الاخبار', 'الاحصائيات', 'مباراة اليوم']) {
      expect(_inWelcome(label), findsOneWidget);
    }
  });

  testWidgets('La barre du bas affiche les 5 onglets', (tester) async {
    await _pumpApp(tester);

    for (final label in ['الاستقبال', 'التشكيلة', 'الاخبار', 'النتائج', 'الاحصائيات']) {
      expect(_inBottomBar(label), findsOneWidget);
    }
  });

  testWidgets('Le bouton « مباراة اليوم » ouvre la page التشكيلة', (tester) async {
    await _pumpApp(tester);

    await tester.tap(_inWelcome('مباراة اليوم'));
    await tester.pumpAndSettle();

    expect(AppNavigation.tabIndex.value, AppNavigation.teams);
  });

  testWidgets('Le menu hamburger ouvre la page الملاعبية', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(PopupMenuItem<int>, 'الملاعبية'));
    await tester.pumpAndSettle();

    expect(AppNavigation.tabIndex.value, AppNavigation.players);
    expect(find.text('Aucun joueur. Ajoutez-en avec le bouton +.'), findsOneWidget);
  });

  testWidgets("L'onglet الاخبار ouvre la page des actualités", (tester) async {
    await _pumpApp(tester);

    await tester.tap(_inBottomBar('الاخبار'));
    await tester.pumpAndSettle();

    expect(AppNavigation.tabIndex.value, AppNavigation.news);
    expect(find.byType(NewsScreen), findsOneWidget);
    expect(find.text('أخبار الفريقين'), findsOneWidget);
  });

  testWidgets("Le tableau des équipes s'étire sur toute la largeur", (tester) async {
    await _pumpApp(tester);

    await tester.tap(_inBottomBar('الاحصائيات'));
    await tester.pumpAndSettle();

    final tableWidth = tester.getSize(find.byType(TeamsComparisonTable)).width;
    final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(tableWidth, screenWidth - 32); // padding horizontal de 16 de chaque côté
  });

  testWidgets('Un clic sur une équipe ouvre sa carte détaillée', (tester) async {
    await _pumpApp(tester);

    await tester.tap(_inBottomBar('الاحصائيات'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Na7la Team'));
    await tester.pumpAndSettle();

    expect(find.text('النحلة'), findsOneWidget);
    expect(find.text('نسبة الفوز'), findsOneWidget);
    expect(find.text('فارق الأهداف'), findsOneWidget);
  });

  testWidgets('Un clic sur un joueur ouvre sa carte détaillée', (tester) async {
    await _pumpApp(tester, players: [
      Player(
        id: 'p1',
        name: 'Aymen',
        position: 'Milieu',
        na7laScore: 5,
        blueScore: 3,
        won: 4,
        lost: 2,
        draws: 2,
      ),
    ]);

    await tester.tap(_inBottomBar('الاحصائيات'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aymen'));
    await tester.pumpAndSettle();

    expect(find.text('مع النحلة'), findsOneWidget);
    expect(find.text('أفضلية النحلة'), findsWidgets);
  });
}