import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUser {
  AppUser({
    required this.nom,
    required this.email,
    required this.password,
    this.telephone = '',
    this.contactNom = '',
    this.contactTel = '',
    this.rappels = true,
    this.alertesStock = true,
  });

  // Ces champs sont modifiables depuis la page Profil.
  String nom;
  String email;
  final String password;
  String telephone;
  String contactNom;
  String contactTel;
  bool rappels;
  bool alertesStock;

  String get prenom {
    final parts = nom.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? nom : parts.first;
  }

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'email': email,
    'password': password,
    'telephone': telephone,
    'contactNom': contactNom,
    'contactTel': contactTel,
    'rappels': rappels,
    'alertesStock': alertesStock,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    nom: (json['nom'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    password: (json['password'] ?? '').toString(),
    telephone: (json['telephone'] ?? '').toString(),
    contactNom: (json['contactNom'] ?? '').toString(),
    contactTel: (json['contactTel'] ?? '').toString(),
    rappels: json['rappels'] is bool ? json['rappels'] as bool : true,
    alertesStock:
        json['alertesStock'] is bool ? json['alertesStock'] as bool : true,
  );
}

class AuthStore extends ChangeNotifier {
  AuthStore._();
  static final AuthStore instance = AuthStore._();

  static const String _usersKey = 'meditrack_users_v1';
  static const String _currentUserEmailKey = 'meditrack_current_user_email_v1';

  final List<AppUser> _users = [];
  bool _loaded = false;

  AppUser? currentUser;

  Future<void> init() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();

    final rawUsers = prefs.getStringList(_usersKey) ?? [];
    _users
      ..clear()
      ..addAll(
        rawUsers.map((item) {
          final map = jsonDecode(item) as Map<String, dynamic>;
          return AppUser.fromJson(map);
        }),
      );

    final savedEmail = prefs.getString(_currentUserEmailKey);
    if (savedEmail != null && savedEmail.isNotEmpty) {
      for (final u in _users) {
        if (u.email.toLowerCase() == savedEmail.toLowerCase()) {
          currentUser = u;
          break;
        }
      }
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist(SharedPreferences prefs) async {
    final encoded = _users.map((u) => jsonEncode(u.toJson())).toList();
    await prefs.setStringList(_usersKey, encoded);

    if (currentUser != null) {
      await prefs.setString(_currentUserEmailKey, currentUser!.email);
    } else {
      await prefs.remove(_currentUserEmailKey);
    }
  }

  Future<bool> register({
    required String nom,
    required String email,
    required String password,
  }) async {
    await init();
    final mail = email.trim().toLowerCase();
    final exists = _users.any((u) => u.email.toLowerCase() == mail);
    if (exists) return false;

    _users.add(AppUser(nom: nom.trim(), email: mail, password: password));

    final prefs = await SharedPreferences.getInstance();
    await _persist(prefs);
    notifyListeners();
    return true;
  }

  Future<AppUser?> login(String identifiant, String password) async {
    await init();
    final id = identifiant.trim().toLowerCase();

    for (final u in _users) {
      final match = u.email.toLowerCase() == id || u.nom.toLowerCase() == id;
      if (match && u.password == password) {
        currentUser = u;
        final prefs = await SharedPreferences.getInstance();
        await _persist(prefs);
        notifyListeners();
        return u;
      }
    }
    return null;
  }

  Future<void> logout() async {
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserEmailKey);
    notifyListeners();
  }

  /// Met à jour le profil de l'utilisateur connecté.
  /// Retourne null si OK, sinon la clé du message d'erreur (traduite par context.tr).
  Future<String?> updateCurrentUser({
    String? nom,
    String? email,
    String? telephone,
    String? contactNom,
    String? contactTel,
    bool? rappels,
    bool? alertesStock,
  }) async {
    await init();
    final u = currentUser;
    if (u == null) return 'not_logged_in';

    if (email != null) {
      final mail = email.trim().toLowerCase();
      final pris = _users.any((x) => x != u && x.email.toLowerCase() == mail);
      if (pris) return 'email_exists';
      u.email = mail;
    }

    if (nom != null) u.nom = nom.trim();
    if (telephone != null) u.telephone = telephone;
    if (contactNom != null) u.contactNom = contactNom;
    if (contactTel != null) u.contactTel = contactTel;
    if (rappels != null) u.rappels = rappels;
    if (alertesStock != null) u.alertesStock = alertesStock;

    final prefs = await SharedPreferences.getInstance();
    await _persist(prefs);
    notifyListeners();
    return null;
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;

  static const Color green = Color(0xFF07845C);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Widget buildField({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool password = false,
    bool confirmPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    bool hidden = confirmPassword ? hideConfirmPassword : hidePassword;

    return Container(
      height: 53,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 231, 228, 228),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: password || confirmPassword ? hidden : false,
        style: const TextStyle(fontSize: 12, color: Colors.black87),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(255, 138, 135, 135),
          ),
          prefixIcon: Icon(icon, size: 19, color: Colors.black87),
          suffixIcon: password || confirmPassword
              ? IconButton(
                  icon: Icon(
                    hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: const Color.fromARGB(255, 136, 134, 134),
                  ),
                  onPressed: () {
                    setState(() {
                      if (confirmPassword) {
                        hideConfirmPassword = !hideConfirmPassword;
                      } else {
                        hidePassword = !hidePassword;
                      }
                    });
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> createAccount() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final pass = passwordController.text;
    final confirm = confirmController.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty || confirm.isEmpty) {
      _snack('Veuillez remplir tous les champs');
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _snack('Adresse e-mail invalide');
      return;
    }

    if (pass.length < 6) {
      _snack('Le mot de passe doit contenir au moins 6 caractères');
      return;
    }

    if (pass != confirm) {
      _snack('Les mots de passe ne correspondent pas');
      return;
    }

    final ok = await AuthStore.instance.register(
      nom: name,
      email: email,
      password: pass,
    );

    if (!mounted) return;

    if (!ok) {
      _snack('Un compte existe déjà avec cet e-mail');
      return;
    }

    _snack('Compte créé avec succès !');

    Navigator.pop(context, email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              bottom: 0,
              right: 0,
              left: 0,
              height: 195 + MediaQuery.of(context).padding.bottom,
              child: Image.asset(
                'assets/images/backgraoundcolor_b.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),

            SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),

                      // Back button and title
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new,
                              size: 17,
                              color: Color.fromARGB(255, 0, 125, 89),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Créer un compte',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 2, 97, 75),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      Center(
                        child: Image.asset(
                          'assets/images/login.png',
                          width: 80,
                          height: 80,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.medication,
                            size: 60,
                            color: green,
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      buildField(
                        hint: 'Nom complet',
                        icon: Icons.person,
                        controller: nameController,
                      ),
                      buildField(
                        hint: 'Email',
                        icon: Icons.email,
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      buildField(
                        hint: 'Mot de passe',
                        icon: Icons.lock,
                        controller: passwordController,
                        password: true,
                      ),
                      buildField(
                        hint: 'Confirmer le mot de passe',
                        icon: Icons.lock,
                        controller: confirmController,
                        confirmPassword: true,
                      ),

                      const SizedBox(height: 20),

                      // Create account button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: createAccount,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text(
                            'Créer un compte',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // Login link
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 11,
                                color: Color.fromARGB(255, 12, 17, 16),
                              ),
                              children: [
                                TextSpan(text: 'Déjà un compte ? '),
                                TextSpan(
                                  text: 'Se connecter',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(255, 9, 112, 85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 190),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD1F2E9)
      ..style = PaintingStyle.fill;

    final path = Path();

    path.moveTo(0, 25);

    path.quadraticBezierTo(
      size.width * 0.20,
      size.height * 0.48,
      size.width * 0.48,
      15,
    );

    path.quadraticBezierTo(size.width * 0.75, -10, size.width, 28);

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = const Color(0xFF9FE3D3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final borderPath = Path()
      ..moveTo(0, 25)
      ..quadraticBezierTo(
        size.width * 0.20,
        size.height * 0.48,
        size.width * 0.48,
        15,
      )
      ..quadraticBezierTo(size.width * 0.75, -10, size.width, 28);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}