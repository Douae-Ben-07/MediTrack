import 'package:flutter/material.dart';
import 'package:meditrack/data/repositories/user_repository.dart';
import 'package:meditrack/domain/models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final UserRepository _userRepository = UserRepository();

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isSeniorMode = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isSeniorMode => _isSeniorMode;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Connexion
  Future<bool> login(String username, String password) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final user = await _userRepository.login(username, password);
      if (user == null) {
        _errorMessage = 'Identifiant ou mot de passe incorrect.';
        _setLoading(false);
        return false;
      }
      _currentUser = user;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de la connexion : $e';
      _setLoading(false);
      return false;
    }
  }

  // Inscription
  Future<bool> register({
    required String username,
    required String password,
    String? nomComplet,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final id = await _userRepository.register(
        username: username,
        password: password,
        nomComplet: nomComplet,
      );
      if (id <= 0) {
        _errorMessage = 'Impossible de créer le compte.';
        _setLoading(false);
        return false;
      }
      final created = await _userRepository.getUserById(id);
      _currentUser = created;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Invalid argument(s): ', '');
      _setLoading(false);
      return false;
    }
  }

  // Basculer entre Mode Standard et Mode Senior
  void toggleSeniorMode(bool enabled) {
    _isSeniorMode = enabled;
    notifyListeners();
  }

  // Déconnexion
  void logout() {
    _currentUser = null;
    _isSeniorMode = false;
    _errorMessage = null;
    notifyListeners();
  }
}