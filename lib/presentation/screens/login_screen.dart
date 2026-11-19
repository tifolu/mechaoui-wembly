import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mechaoui_foot/core/constants/app_colors.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isSignUp = false; // Bascule entre Connexion et Inscription
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;

  // Couleur jaune abeille vibrante
  static const Color beeYellow = Color(0xFFFFD700);
  static const Color beeYellowDeep = Color(0xFFF5A623);
  static const Color beeDark = Color(0xFF1A1A1A);

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13),
      prefixIcon: Icon(icon, size: 20, color: beeYellow.withValues(alpha: 0.9)),
      suffixIcon: suffixIcon,
      suffixIconColor: Colors.white70,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.08),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: beeYellow, width: 1.6),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
      ),
      isDense: true,
    );
  }

  void _submit() async {
    setState(() => _errorMessage = null);
    final auth = context.read<AuthProvider>();
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'معطياتك ناقصة ... كمل الحقول من فضلك');
      return;
    }

    String? error;
    if (_isSignUp) {
      // Si c'est l'inscription, on vérifie si c'est l'admin désigné
      String role = (password == "na7la2026_admin" || email.toLowerCase().contains("admin"))
          ? 'admin'
          : 'user';
      error = await auth.signUpWithEmail(email, password, role: role);
    } else {
      error = await auth.signInWithEmail(email, password);
    }

    if (error != null && mounted) {
      setState(() => _errorMessage = error);
    }
  }

  void _googleLogin() async {
    setState(() => _errorMessage = null);
    final auth = context.read<AuthProvider>();
    String? error = await auth.signInWithGoogle();
    if (error != null && mounted) {
      setState(() => _errorMessage = error);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/fond-login.jpeg'),
              fit: BoxFit.cover,
            ),
          ),
          // Voile dégradé : plus sombre en haut et en bas pour le contraste
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.black.withValues(alpha: 0.45),
                  Colors.black.withValues(alpha: 0.78),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Emblème / Logo avec anneau dégradé
                      Container(
                        width: 148,
                        height: 148,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [beeYellow, AppColors.bluePrimary],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: beeYellow.withValues(alpha: 0.30),
                              blurRadius: 32,
                              offset: const Offset(0, 10),
                            ),
                            BoxShadow(
                              color: AppColors.bluePrimary.withValues(alpha: 0.30),
                              blurRadius: 32,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo-blanc.jpeg',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                          children: [
                            TextSpan(
                              text: 'NA7LA ',
                              style: TextStyle(color: beeYellow),
                            ),
                            TextSpan(
                              text: 'VS ',
                              style: TextStyle(color: Colors.white54, fontSize: 20),
                            ),
                            TextSpan(
                              text: 'BLUE',
                              style: TextStyle(color: Color(0xFF60A5FA)),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'شويان في كنف الروح الرياضية',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.white.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Carte « verre dépoli » (glassmorphism)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                                width: 1.2,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.10),
                                  Colors.white.withValues(alpha: 0.03),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 32,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Badge au-dessus du titre
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: beeYellow.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: beeYellow.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      _isSignUp ? 'حساب جديد' : 'مرحبا بيك مرة أخرى',
                                      style: const TextStyle(
                                        color: beeYellow,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _isSignUp ? 'ادخل معانا في الجمعية' : 'عيش أجواء الذباب و النحلة',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Champ Email
                                TextField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                  cursorColor: beeYellow,
                                  decoration: _fieldDecoration(
                                    label: 'البريد الإلكتروني',
                                    icon: Icons.email_outlined,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Champ Mot de passe
                                TextField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                  cursorColor: beeYellow,
                                  decoration: _fieldDecoration(
                                    label: 'كلمة المرور',
                                    icon: Icons.lock_outline_rounded,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () => setState(
                                              () => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.red.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.error_outline,
                                            color: Colors.redAccent, size: 18),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: const TextStyle(
                                                color: Colors.redAccent, fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],

                                // Bouton de validation (dégradé or)
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: const LinearGradient(
                                      colors: [beeYellow, beeYellowDeep],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: beeYellow.withValues(alpha: 0.35),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      foregroundColor: beeDark,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: auth.isLoading ? null : _submit,
                                    child: auth.isLoading
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          color: beeDark, strokeWidth: 2),
                                    )
                                        : Text(
                                      _isSignUp ? 'تسجيل حساب جديد' : 'تسجيل الدخول',
                                      style: const TextStyle(
                                          fontSize: 15, fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // Séparateur circulaire « أو »
                                Row(
                                  children: [
                                    Expanded(
                                        child: Divider(
                                            color: Colors.white.withValues(alpha: 0.2),
                                            thickness: 1)),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(alpha: 0.08),
                                          border: Border.all(
                                              color: beeYellow.withValues(alpha: 0.6),
                                              width: 1.2),
                                        ),
                                        alignment: Alignment.center,
                                        child: const Text(
                                          'أو',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: beeYellow,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                        child: Divider(
                                            color: Colors.white.withValues(alpha: 0.2),
                                            thickness: 1)),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // Bouton Google Sign-In (verre clair)
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    side: BorderSide(
                                        color: Colors.white.withValues(alpha: 0.22)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: auth.isLoading ? null : _googleLogin,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        'assets/images/google.png',
                                        width: 22,
                                        height: 22,
                                        errorBuilder: (context, error, stackTrace) =>
                                        const Icon(
                                          Icons.g_mobiledata,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Text(
                                        'الدخول بواسطة Google',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Bascule Inscription <-> Connexion
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isSignUp = !_isSignUp;
                                      _errorMessage = null;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: beeYellow,
                                  ),
                                  child: Text(
                                    _isSignUp
                                        ? 'لديك حساب بالفعل؟ سجل دخولك هنا'
                                        : 'ليس لديك حساب؟ أنشئ حساباً جديداً',
                                    style: const TextStyle(
                                        fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}