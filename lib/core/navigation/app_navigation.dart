import 'package:flutter/foundation.dart';

/// Pages de l'application (indices de l'IndexedStack dans main.dart).
class AppNavigation {
  static const int home = 0; // الاستقبال
  static const int teams = 1; // التشكيلة / الفرق
  static const int players = 2; // الملاعبية
  static const int news = 3; // الاخبار
  static const int results = 4; // النتائج
  static const int stats = 5; // الاحصائيات / التحليل

  /// Menu hamburger : الاستقبال - الفرق - الملاعبية - النتائج - التحليل
  static const List<int> menuPages = [home, teams, players, results, stats];

  /// Barre du bas : الاستقبال - التشكيلة - الاخبار - النتائج - الاحصائيات
  static const List<int> bottomPages = [home, teams, news, results, stats];

  /// Page affichée au démarrage : الاستقبال
  static final ValueNotifier<int> tabIndex = ValueNotifier<int>(home);
}
