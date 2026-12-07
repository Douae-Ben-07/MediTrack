
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/domain/models/user_model.dart';

class UserRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ==============================
  // INSCRIPTION
  // ==============================

  Future<int> register({
    required String username,
    required String password,
    String? nomComplet,
  }) async {
    final cleanUsername = username.trim();

    if (cleanUsername.isEmpty) {
      throw ArgumentError('Le nom utilisateur est obligatoire.');
    }

    if (password.isEmpty) {
      throw ArgumentError('Le mot de passe est obligatoire.');
    }

    return await _dbHelper.registerUser(
        cleanUsername,
        password,
        nomComplet: nomComplet?.trim()
    );
  }

  // ==============================
  // CONNEXION
  // ==============================

  Future<UserModel?> login(
    String username,
    String password,
  ) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return null;
    }

    final map = await _dbHelper.loginUser(
      username.trim(),
      password,
    );

    if (map == null) return null;

    return UserModel.fromMap(map);
  }

  // ==============================
  // RECHERCHE UTILISATEUR
  // ==============================

  Future<UserModel?> getUserById(int id) async {
    final db = await _dbHelper.database;

    final res = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (res.isEmpty) return null;

    return UserModel.fromMap(res.first);
  }

  // ==============================
  // MODIFICATION DU PROFIL
  // ==============================

  Future<int> updateUser(UserModel user) async {
    final db = await _dbHelper.database;

    if (user.id == null) {
      throw ArgumentError('ID utilisateur obligatoire.');
    }

    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }
}
