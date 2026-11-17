import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  String _role = 'user'; // 'admin' ou 'user'
  bool _isLoading = false;

  User? get user => _user;
  String get role => _role;
  bool get isAdmin => _role == 'admin';
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String get userEmail => _user?.email ?? '';

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    _user = firebaseUser;
    if (_user != null) {
      await _fetchUserRole(_user!.uid);
    } else {
      _role = 'user';
    }
    notifyListeners();
  }

  Future<void> _fetchUserRole(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        _role = doc.data()!['role'] ?? 'user';
      } else {
        _role = 'user';
      }
    } catch (e) {
      _role = 'user';
    }
    notifyListeners();
  }

  // Inscription par Email/Password avec attribution du rôle
  Future<String?> signUpWithEmail(String email, String password, {String role = 'user'}) async {
    try {
      _isLoading = true;
      notifyListeners();

      UserCredential cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Si le mot de passe est l'admin désigné ou si l'email contient admin, on force le rôle admin
      String assignedRole = (password == "na7la2026_admin" || email.toLowerCase().contains("admin"))
          ? 'admin'
          : role;

      // Enregistrer les informations et le rôle dans Firestore
      await _firestore.collection('users').doc(cred.user!.uid).set({
        'email': email,
        'role': assignedRole,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _role = assignedRole;
      _isLoading = false;
      notifyListeners();
      return null; // Succès
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  // Connexion par Email/Password
  Future<String?> signInWithEmail(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      UserCredential cred = await _auth.signInWithEmailAndPassword(email: email, password: password);

      if (cred.user != null) {
        await _fetchUserRole(cred.user!.uid);
      }

      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.toString();
    }
  }

  // Connexion Google (Gmail)
  Future<String?> signInWithGoogle() async {
    try {
      _isLoading = true;
      notifyListeners();

      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        _isLoading = false;
        notifyListeners();
        return 'تم إلغاء تسجيل الدخول';
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential cred = await _auth.signInWithCredential(credential);

      if (cred.user != null) {
        // Vérifier si le document utilisateur existe déjà dans Firestore
        final userDoc = await _firestore.collection('users').doc(cred.user!.uid).get();
        if (!userDoc.exists) {
          // Attribuer le rôle admin si l'email contient "admin", sinon "user"
          String assignedRole = (cred.user!.email?.toLowerCase().contains("admin") ?? false)
              ? 'admin'
              : 'user';

          await _firestore.collection('users').doc(cred.user!.uid).set({
            'email': cred.user!.email,
            'role': assignedRole,
            'createdAt': FieldValue.serverTimestamp(),
          });
          _role = assignedRole;
        } else {
          _role = userDoc.data()?['role'] ?? 'user';
        }
      }

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'فشل تسجيل الدخول بواسطة Google ';
      //return 'فشل تسجيل الدخول بواسطة Google: $e';
    }
  }

  // Déconnexion
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
      await _auth.signOut();
      _user = null;
      _role = 'user';
      notifyListeners();
    } catch (e) {
      // Ignorer ou gérer l'erreur silencieusement sans print
    }
  }
}