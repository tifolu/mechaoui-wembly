import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_colors.dart';
import 'core/navigation/app_navigation.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'data/datasources/firestore_service.dart';
import 'providers/match_provider.dart';
import 'providers/news_provider.dart';
import 'providers/player_provider.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/news_screen.dart';
import 'presentation/screens/admin_match_screen.dart';
import 'presentation/screens/players_management_screen.dart';
import 'presentation/screens/welcome_screen.dart';
import 'presentation/screens/results_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/widgets/app_bottom_bar.dart';
import 'presentation/widgets/app_menu_button.dart';

/// Provider d'authentification pour gérer l'accès Admin vs Utilisateur (visiteur)
class AuthProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  bool _isAdmin = false;

  bool get isAuthenticated => _isAuthenticated;
  bool get isAdmin => _isAdmin;

  void loginAsAdmin() {
    _isAuthenticated = true;
    _isAdmin = true;
    notifyListeners();
  }

  void loginAsUser() {
    _isAuthenticated = true;
    _isAdmin = false;
    notifyListeners();
  }

  void logout() {
    _isAuthenticated = false;
    _isAdmin = false;
    notifyListeners();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final firestoreService = FirestoreService();
  await firestoreService.initializeDefaultPlayersIfEmpty();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider()),
        ChangeNotifierProvider(create: (_) => NewsProvider()),
        ChangeNotifierProvider(create: (_) => MatchProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return MaterialApp(
      title: 'Na7la vs Blue',
      debugShowCheckedModeBanner: false,

      // Configuration de la langue et du sens RTL (Arabe)
      locale: const Locale('ar', 'AE'),
      supportedLocales: const [
        Locale('ar', 'AE'),
        Locale('fr', 'FR'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // Forcer explicitement l'orientation globale de l'interface en mode RTL (Droite à Gauche)
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },

      theme: AppTheme.light,
      // Si l'utilisateur est authentifié (admin ou utilisateur), on affiche l'app principale, sinon l'écran de login
      home: authProvider.isAuthenticated
          ? const MainNavigationScreen()
          : LoginScreen(
        onAdminLoginSuccess: () {
          context.read<AuthProvider>().loginAsAdmin();
        },
        onUserLoginSuccess: () {
          context.read<AuthProvider>().loginAsUser();
        },
      ),
    );
  }
}

/// Écran principal : page d'accueil (الاستقبال), menu hamburger (dans les AppBar)
/// et barre de navigation du bas. Tous pilotent AppNavigation.tabIndex.
class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlayerProvider>();
    final playerNames = provider.allPlayers.map((p) => p.name).toList();

    return Scaffold(
      // IndexedStack : chaque écran garde son état (ex. joueurs déjà sélectionnés)
      body: ValueListenableBuilder<int>(
        valueListenable: AppNavigation.tabIndex,
        builder: (context, page, _) => IndexedStack(
          index: page,
          children: [
            // 0 - الاستقبال
            const WelcomeScreen(),
            // 1 - التشكيلة / الفرق
            AdminMatchScreen(
              availablePlayers:
              playerNames.isNotEmpty ? playerNames : FirestoreService.defaultPlayerNames,
            ),
            // 2 - الملاعبية (gestion des joueurs)
            const PlayersManagementScreen(),
            // 3 - الاخبار
            const NewsScreen(),
            // 4 - النتائج
            const ResultsScreen(),
            // 5 - الاحصائيات / التحليل
            const HomeScreen(),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomBar(),
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const PlaceholderScreen({
    super.key,
    required this.title,
    this.icon = Icons.construction_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppMenuButton(),
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.navyLight, AppColors.navy],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, size: 52, color: AppColors.accentGold),
              ),
              const SizedBox(height: 24),
              Text(
                ' $title في طور الإنجاز ... ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}