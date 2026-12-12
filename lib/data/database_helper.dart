import 'dart:async';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('meditrack.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onOpen: _ensureColumns,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('PRAGMA foreign_keys = ON');

    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        nom_complet TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE medicaments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        nom TEXT NOT NULL,
        dosage TEXT NOT NULL,
        forme TEXT NOT NULL,
        stock_actuel INTEGER NOT NULL,
        stock_seuil INTEGER NOT NULL,
        date_debut TEXT,
        date_fin TEXT,
        contact_urgence TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE traitements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicament_id INTEGER NOT NULL,
        heure_prise TEXT NOT NULL,
        frequence TEXT NOT NULL,
        FOREIGN KEY (medicament_id) REFERENCES medicaments (id)
        ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE prises_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        traitement_id INTEGER NOT NULL,
        date_heure TEXT NOT NULL,
        statut TEXT NOT NULL,
        temps_retard_max INTEGER DEFAULT 30,
        date_prevue TEXT,
        FOREIGN KEY (traitement_id) REFERENCES traitements (id)
        ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS
      idx_prises_log_traitement_date
      ON prises_log(traitement_id, date_prevue)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureColumns(db);
  }

  Future<void> _ensureColumns(Database db) async {
    final medicamentInfo = await db.rawQuery('PRAGMA table_info(medicaments)');

    final medicamentCols = medicamentInfo
        .map((r) => (r['name'] ?? '').toString())
        .toSet();

    if (!medicamentCols.contains('date_debut')) {
      await db.execute('ALTER TABLE medicaments ADD COLUMN date_debut TEXT');
    }

    if (!medicamentCols.contains('date_fin')) {
      await db.execute('ALTER TABLE medicaments ADD COLUMN date_fin TEXT');
    }

    if (!medicamentCols.contains('contact_urgence')) {
      await db.execute(
        'ALTER TABLE medicaments ADD COLUMN contact_urgence TEXT',
      );
    }

    final priseInfo = await db.rawQuery('PRAGMA table_info(prises_log)');

    final priseCols = priseInfo
        .map((r) => (r['name'] ?? '').toString())
        .toSet();

    if (!priseCols.contains('date_prevue')) {
      await db.execute('ALTER TABLE prises_log ADD COLUMN date_prevue TEXT');
    }

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS
      idx_prises_log_traitement_date
      ON prises_log(traitement_id, date_prevue)
    ''');
  }

  // ==========================================
  // UTILISATEURS
  // ==========================================

  Future<int> registerUser(
    String username,
    String password, {
    String? nomComplet,
  }) async {
    final db = await instance.database;

    return await db.insert('users', {
      'username': username,
      'password': password,
      'nom_complet': nomComplet ?? username,
    });
  }

  Future<Map<String, dynamic>?> loginUser(
    String username,
    String password,
  ) async {
    final db = await instance.database;

    final res = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );

    if (res.isNotEmpty) return res.first;
    return null;
  }

  // ==========================================
  // MEDICAMENTS
  // ==========================================

  Future<int> insertMedicament(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('medicaments', row);
  }

  Future<List<Map<String, dynamic>>> getMedicamentsByUser(int userId) async {
    final db = await instance.database;

    return await db.query(
      'medicaments',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
  }

  Future<int> decrementStock(int medicamentId) async {
    final db = await instance.database;

    return await db.rawUpdate(
      '''
      UPDATE medicaments
      SET stock_actuel = stock_actuel - 1
      WHERE id = ? AND stock_actuel > 0
    ''',
      [medicamentId],
    );
  }

  Future<int> updateMedicament(Map<String, dynamic> row) async {
    final db = await instance.database;

    return await db.update(
      'medicaments',
      row,
      where: 'id = ?',
      whereArgs: [row['id']],
    );
  }

  Future<int> deleteMedicament(int id) async {
    final db = await instance.database;

    return await db.delete('medicaments', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getMedicamentsStockFaible(
    int userId,
  ) async {
    final db = await instance.database;

    return await db.rawQuery(
      '''
      SELECT * FROM medicaments
      WHERE user_id = ? AND stock_actuel <= stock_seuil
    ''',
      [userId],
    );
  }

  // ==========================================
  // TRAITEMENTS
  // ==========================================

  Future<int> insertTraitement(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('traitements', row);
  }

  Future<List<Map<String, dynamic>>> getTraitementsByMedicament(
    int medicamentId,
  ) async {
    final db = await instance.database;

    return await db.query(
      'traitements',
      where: 'medicament_id = ?',
      whereArgs: [medicamentId],
    );
  }

  Future<int> deleteTraitement(int id) async {
    final db = await instance.database;

    return await db.delete('traitements', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // CALCUL DE LA DATE PREVUE
  // ==========================================

  DateTime _construireDatePrevue(String heurePrise, DateTime jour) {
    final parts = heurePrise.split(':');

    if (parts.length != 2) {
      return DateTime(jour.year, jour.month, jour.day);
    }

    final hh = int.tryParse(parts[0]) ?? 0;
    final mm = int.tryParse(parts[1]) ?? 0;

    return DateTime(jour.year, jour.month, jour.day, hh, mm);
  }

  String _statutSelonHeure(
    String heurePrise,
    int tolerance,
    DateTime maintenant,
  ) {
    final prevue = _construireDatePrevue(heurePrise, maintenant);

    final retard = maintenant.difference(prevue).inMinutes;

    if (retard > tolerance) {
      return 'RETARD';
    }

    return 'PRIS';
  }

  // ==========================================
  // ENREGISTRER UNE PRISE
  // ==========================================

  Future<bool> validerPrise({
    required int traitementId,
    String statut = 'PRIS',
    int tempsRetardMax = 30,
  }) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final traitements = await txn.query(
        'traitements',
        where: 'id = ?',
        whereArgs: [traitementId],
      );

      if (traitements.isEmpty) return false;

      final traitement = traitements.first;

      final medicamentId = traitement['medicament_id'] as int;

      final heurePrise = (traitement['heure_prise'] ?? '').toString();

      final maintenant = DateTime.now();

      final datePrevue = _construireDatePrevue(heurePrise, maintenant);

      // Vérifier si cette dose est déjà enregistrée.
      final dejaEnregistree = await txn.query(
        'prises_log',
        where: 'traitement_id = ? AND date_prevue = ?',
        whereArgs: [traitementId, datePrevue.toIso8601String()],
        limit: 1,
      );

      if (dejaEnregistree.isNotEmpty) {
        return false;
      }

      var normalized = statut.toUpperCase();

      if (normalized == 'PRIS' || normalized == 'VALIDE') {
        normalized = _statutSelonHeure(heurePrise, tempsRetardMax, maintenant);
      }

      if (normalized == 'EN_RETARD') {
        normalized = 'RETARD';
      }

      final consommeStock = normalized == 'PRIS' || normalized == 'RETARD';

      // Enregistrer d'abord la prise.
      final logId = await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': maintenant.toIso8601String(),
        'date_prevue': datePrevue.toIso8601String(),
        'statut': normalized,
        'temps_retard_max': tempsRetardMax,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      if (logId == 0) return false;

      // Le stock diminue uniquement si le médicament a été pris.
      if (consommeStock) {
        final updated = await txn.rawUpdate(
          '''
          UPDATE medicaments
          SET stock_actuel = stock_actuel - 1
          WHERE id = ? AND stock_actuel > 0
        ''',
          [medicamentId],
        );

        if (updated == 0) {
          await txn.delete('prises_log', where: 'id = ?', whereArgs: [logId]);

          return false;
        }
      }

      return true;
    });
  }

  // ==========================================
  // ENREGISTRER UNE DOSE MANQUEE
  // ==========================================

  Future<bool> enregistrerDoseManquee({
    required int traitementId,
    int tempsRetardMax = 30,
    DateTime? datePrevue,
  }) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final traitements = await txn.query(
        'traitements',
        where: 'id = ?',
        whereArgs: [traitementId],
      );

      if (traitements.isEmpty) return false;

      final heurePrise = (traitements.first['heure_prise'] ?? '').toString();

      final prevue =
          datePrevue ?? _construireDatePrevue(heurePrise, DateTime.now());

      // Ne jamais enregistrer deux fois la même dose.
      final dejaEnregistree = await txn.query(
        'prises_log',
        where: 'traitement_id = ? AND date_prevue = ?',
        whereArgs: [traitementId, prevue.toIso8601String()],
        limit: 1,
      );

      if (dejaEnregistree.isNotEmpty) {
        return false;
      }

      final id = await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': DateTime.now().toIso8601String(),
        'date_prevue': prevue.toIso8601String(),
        'statut': 'MANQUE',
        'temps_retard_max': tempsRetardMax,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      return id != 0;
    });
  }

  // ==========================================
  // INSERTION GENERIQUE
  // ==========================================

  Future<int> insertPriseLog(
    int traitementId,
    String statut, {
    int tempsRetardMax = 30,
    DateTime? dateHeure,
  }) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final traitements = await txn.query(
        'traitements',
        where: 'id = ?',
        whereArgs: [traitementId],
      );

      if (traitements.isEmpty) return 0;

      final heurePrise = (traitements.first['heure_prise'] ?? '').toString();

      final evenement = dateHeure ?? DateTime.now();

      final prevue = _construireDatePrevue(heurePrise, evenement);

      return await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': evenement.toIso8601String(),
        'date_prevue': prevue.toIso8601String(),
        'statut': statut.toUpperCase(),
        'temps_retard_max': tempsRetardMax,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
  }

  // ==========================================
  // HISTORIQUE
  // ==========================================

  Future<List<Map<String, dynamic>>> getPrisesByTraitement(
    int traitementId,
  ) async {
    final db = await instance.database;

    return await db.query(
      'prises_log',
      where: 'traitement_id = ?',
      whereArgs: [traitementId],
      orderBy: 'date_heure DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getHistoriqueCompletByUser(
    int userId,
  ) async {
    final db = await instance.database;

    return await db.rawQuery(
      '''
      SELECT
        p.id,
        p.traitement_id,
        p.date_heure,
        p.date_prevue,
        p.statut,
        p.temps_retard_max,
        m.nom AS medicament_nom,
        m.dosage,
        t.heure_prise
      FROM prises_log p
      INNER JOIN traitements t ON p.traitement_id = t.id
      INNER JOIN medicaments m ON t.medicament_id = m.id
      WHERE m.user_id = ?
      ORDER BY p.date_heure DESC
    ''',
      [userId],
    );
  }

  // ==========================================
  // FERMER DATABASE
  // ==========================================

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}
