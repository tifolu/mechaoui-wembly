import 'package:flutter/material.dart';
import 'package:na7la_vs_blue/core/constants/app_colors.dart';
import 'package:provider/provider.dart';
//import '../../core/constants/app_colors.dart';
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
  static const Color beeDark = Color(0xFF1A1A1A);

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
          decoration: BoxDecoration(
            // Image de fond avec assombrissement pour faire ressortir le texte
            image: DecorationImage(
              image: const AssetImage('assets/images/fond-login.jpeg'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.65), // Voile sombre pour le contraste
                BlendMode.darken,
              ),
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Emblème / Logo
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: beeYellow.withValues(alpha: 0.15),
                        border: Border.all(
                          color: beeYellow,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: beeYellow.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/logo-blanc.jpeg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                        children: [
                          TextSpan(
                            text: 'NA7LA ',
                            style: TextStyle(color: beeYellow),
                          ),
                          TextSpan(
                            text: 'VS ',
                            style: TextStyle(color: Colors.white70, fontSize: 20),
                          ),
                          TextSpan(
                            text: 'BLUE',
                            style: TextStyle(color: Color(0xFF60A5FA)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'شويان في كنف الروح الرياضية',
                      style: TextStyle(
                        fontSize: 24,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Carte du formulaire avec effet de transparence (Opacité élégante)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.5), // Opacité appliquée ici
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: beeYellow.withValues(alpha: 1),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isSignUp ? 'ادخل معانا في الجمعية' : 'عيش أجواء الذباب و النحلة',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: beeDark,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Champ Email
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'البريد الإلكتروني',
                              prefixIcon: const Icon(Icons.email_outlined, size: 20, color: beeDark),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.7),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: beeYellow, width: 2),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.blueDarkText, width: 1),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Champ Mot de passe
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: beeDark),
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
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.7),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: beeYellow, width: 2),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: AppColors.blueDarkText, width: 1),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (_errorMessage != null) ...[
                            Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.red, fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Bouton de validation
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: beeYellow,
                              foregroundColor: beeDark,
                              elevation: 2,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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
                          const SizedBox(height: 16),

                          // Séparateur circulaire « أو »
                          Row(
                            children: [
                              Expanded(child: Divider(color: AppColors.blueDarkText, thickness: 1)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.blueDarkText,
                                    border: Border.all(color: beeYellow, width: 1.5),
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
                              Expanded(child: Divider(color: AppColors.blueDarkText, thickness: 1)),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Bouton Google Sign-In avec l'image assets/images/google.png
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.blueDarkText.withValues(alpha: 0.7),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              side: const BorderSide(color: beeYellow, width: 1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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
                                  errorBuilder: (context, error, stackTrace) => const Icon(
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
                                    color: Color(0xFFFFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Bascule Inscription <-> Connexion
                          TextButton(
                            onPressed: () => setState(() => _isSignUp = !_isSignUp),
                            child: Text(
                              _isSignUp
                                  ? 'لديك حساب بالفعل؟ سجل دخولك هنا'
                                  : 'ليس لديك حساب؟ أنشئ حساباً جديداً',
                              style: const TextStyle(color: beeDark, fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}