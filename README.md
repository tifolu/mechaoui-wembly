# ⚽ Mechaoui Wembly FC (MWF) — Na7la vs Blue

Application mobile **Flutter** qui fait vivre le derby de la collectivité **Mechaoui Wembly** : deux équipes rivales,
**Na7la** 🐝 et **Blue** 💙, des matchs organisés régulièrement, des statistiques complètes et une feuille de match
partagée en image.

<p align="center">
  <img src="assets/images/logo-blanc.jpeg" width="120" alt="Logo Mechaoui Wembly">
</p>

---

## 📱 Fonctionnalités

### 🏠 استقبال (Accueil)
- Page d'accueil avec logo animé et 4 raccourcis : المباريات، الأخبار، الإحصائيات، مباراة اليوم
- Fond "sport" avec effets visuels

### 🔵🟡 التشكيلة (Match du jour)
- Sélection de la composition des deux équipes (**9 joueurs max/équipe**, triés par poste : gardien, défenseur, milieu, attaquant, polyvalent)
- Jauge de répartition des matchs joués pour chaque joueur lors de la sélection
- Saisie du score en direct (incrément/décrément)
- **Génération d'un poster de match** (screenshot du widget) avec :
  - 💾 téléchargement dans la galerie
  - 📤 partage (Facebook, WhatsApp…) avec légende copiée automatiquement
- Sauvegarde du match avec **date et heure personnalisées** (réservé aux admins)

### 📊 الإحصائيات (Statistiques)
- Tableau comparatif des deux équipes : joués / victoires / défaites / nuls / % de victoire
- **Calcul dynamique** des statistiques de chaque joueur à partir des matchs Firestore :
  - participations totales, avec Na7la et avec Blue
  - victoires, défaites, nuls (déduits du résultat de l'équipe du joueur)
- Filtres : tous / أفضليّة Na7la / أفضليّة Blue + barre de recherche
- Feuille de détail par joueur (نسبة rejoindre الفريقين) et par équipe au tap

### 🏆 النتائج (Historique)
- Liste de tous les matchs avec carte colorée selon le vainqueur
- Filtre par **mois/année**
- Détail d'un match : score, date, heure, **compositions des deux équipes**, notes
- Ajout rapide d'une rencontre (admin)

### 📰 الأخبار (Actualités)
- Fil d'actualités du club
- **Commentaires** sur chaque actualité

### ℹ️ حول التطبيق
- Fiche intégrée au menu hamburger : description, fonctionnalités, version et auteur

### 🔐 Rôles
- **Administrateur** : compositions, scores, sauvegarde des matchs, ajout de joueurs
- **Utilisateur** : consultation, partage, commentaires
- Connexion : e-mail/mot de passe ou **Google Sign-In** (Firebase Auth)

---

## 🛠️ Stack technique

| Élément | Techno |
|---|---|
| Framework | Flutter (Dart 3, Material 3) |
| État | `provider` (ChangeNotifier) |
| Backend | Firebase (Auth, **Cloud Firestore** temps réel, Storage) |
| Partage | `share_plus` + `path_provider` |
| Capture | `screenshot` |
| Galerie | `gal` |
|go Localisation | Arabe (ar_TN, RTL forcé) + français |

### Architecture du projet

```text
lib/
├── core/
│   ├── constants/        # app_colors.dart — palette Na7la/Blue
│   ├── navigation/       # app_navigation.dart — index d'onglet global (ValueNotifier)
│   └── theme/            # app_theme.dart
├── data/
│   ├── datasources/      # match_service.dart, firestore_service.dart (flux temps réel)
│   └── models/           # match_model.dart, player_model.dart, team_stats.dart
├── providers/            # match_provider, player_provider, auth_provider, news_provider
└── presentation/
    ├── screens/          # welcome, admin_match, players_management, results, stats, news, login
    └── widgets/          # menu, poster, jauges, boutons, fiches de détail, à propos
