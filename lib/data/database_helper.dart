import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  // ==========================================================
  //  VALEURS NORMALES (pour tester vite : 1 / 2 / 3)
  // ==========================================================

  /// Au-delà de ce délai après l'heure prévue, la prise est "en retard".
  static const int toleranceALHeureMinutes = 5;

  /// Au-delà de ce délai, la dose est "manquée" (+ SMS d'urgence).
  static const int delaiMaxMinutes = 30;

  /// Marge avant que le rattrapage marque une dose comme manquée
  /// (laisse le temps à l'alarme / DoseWatcher d'envoyer le SMS).
  static const int margeRattrapageMinutes = 60;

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
      version: 4,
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
        nom_traitement TEXT,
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
        nomTraitement TEXT,
        heure_prise TEXT NOT NULL,
        frequence TEXT NOT NULL,
        cree_le TEXT,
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

    // Colonne utilisée par le formulaire d'ajout du médicament.
    // Elle est ajoutée aussi aux bases déjà installées.
    if (!medicamentCols.contains('nom_traitement')) {
      await db.execute(
        'ALTER TABLE medicaments ADD COLUMN nom_traitement TEXT',
      );
    }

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

    final traitementInfo = await db.rawQuery('PRAGMA table_info(traitements)');
    final traitementCols = traitementInfo
        .map((r) => (r['name'] ?? '').toString())
        .toSet();

    if (!traitementCols.contains('cree_le')) {
      await db.execute('ALTER TABLE traitements ADD COLUMN cree_le TEXT');
    }
    if (!traitementCols.contains('nomTraitement')) {
      await db.execute('ALTER TABLE traitements ADD COLUMN nomTraitement TEXT');
    }

    // Si une ancienne colonne "nom" existait avant la migration, on récupère sa valeur.
    if (traitementCols.contains('nom')) {
      await db.execute('''
        UPDATE traitements
        SET nomTraitement = nom
        WHERE (nomTraitement IS NULL OR TRIM(nomTraitement) = '')
          AND nom IS NOT NULL AND TRIM(nom) != ''
      ''');
    }

    // Les anciens traitements comptent à partir de maintenant
    // (pas de doses "manquées" rétroactives).
    await db.execute(
      'UPDATE traitements SET cree_le = ? WHERE cree_le IS NULL',
      [DateTime.now().toIso8601String()],
    );

    // Les anciens traitements reprennent le nom de leur médicament.
    await db.execute('''
      UPDATE traitements
      SET nomTraitement = (
        SELECT m.nom FROM medicaments m WHERE m.id = traitements.medicament_id
      )
      WHERE nomTraitement IS NULL OR TRIM(nomTraitement) = ''
    ''');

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

  /// Retrouve un utilisateur sans mot de passe
  /// (sert à restaurer la session "Se souvenir de moi").
  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    final db = await instance.database;

    final res = await db.query(
      'users',
      where: 'LOWER(username) = LOWER(?)',
      whereArgs: [username.trim()],
      limit: 1,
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

  Future<bool> updateMedicamentComplet({
    required int medicamentId,
    required Map<String, String> data,
  }) async {
    final db = await instance.database;

    final heures = (data['heures'] ?? '')
        .split('|')
        .map((h) => h.trim())
        .where((h) => h.isNotEmpty)
        .toList();

    if (heures.isEmpty) return false;

    final frequence = int.tryParse(data['frequence'] ?? '') ?? 1;

    if (frequence < 1 || heures.length != frequence) {
      return false;
    }

    return await db.transaction((txn) async {
      final medicaments = await txn.query(
        'medicaments',
        where: 'id = ?',
        whereArgs: [medicamentId],
        limit: 1,
      );

      if (medicaments.isEmpty) return false;

      final updated = await txn.update(
        'medicaments',
        {
          'nom': data['nom']?.trim() ?? '',
          'dosage': data['dosage']?.trim() ?? '',
          'forme': data['forme']?.trim() ?? '',
          'stock_actuel': int.tryParse(data['quantite'] ?? '') ?? 0,
          'stock_seuil': int.tryParse(data['seuil'] ?? '') ?? 0,
          'date_debut': (data['dateDebut'] ?? '').trim().isEmpty
              ? null
              : data['dateDebut']!.trim(),
          'date_fin': (data['dateFin'] ?? '').trim().isEmpty
              ? null
              : data['dateFin']!.trim(),
          'contact_urgence': (data['contact'] ?? '').trim().isEmpty
              ? null
              : data['contact']!.trim(),
        },
        where: 'id = ?',
        whereArgs: [medicamentId],
      );

      if (updated == 0) return false;

      final anciens = await txn.query(
        'traitements',
        where: 'medicament_id = ?',
        whereArgs: [medicamentId],
        orderBy: 'id ASC',
      );

      for (int i = 0; i < heures.length; i++) {
        final traitementData = {
          'heure_prise': heures[i],
          'frequence': '${frequence}x/jour',
        };

        if (i < anciens.length) {
          await txn.update(
            'traitements',
            traitementData,
            where: 'id = ?',
            whereArgs: [anciens[i]['id']],
          );
        } else {
          await txn.insert('traitements', {
            ...traitementData,
            'medicament_id': medicamentId,
            'nomTraitement': medicaments.first['nom'],
            'cree_le': DateTime.now().toIso8601String(),
          });
        }
      }

      if (anciens.length > heures.length) {
        for (int i = heures.length; i < anciens.length; i++) {
          final traitementId = anciens[i]['id'] as int;

          final logs = await txn.query(
            'prises_log',
            columns: ['id'],
            where: 'traitement_id = ?',
            whereArgs: [traitementId],
            limit: 1,
          );

          if (logs.isNotEmpty) {
            throw Exception(
              'Impossible de supprimer un horaire qui possède un historique.',
            );
          }

          await txn.delete(
            'traitements',
            where: 'id = ?',
            whereArgs: [traitementId],
          );
        }
      }

      return true;
    });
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

    final data = Map<String, dynamic>.from(row);
    data.putIfAbsent('cree_le', () => DateTime.now().toIso8601String());

    // Compatibilité si un appelant passe encore 'nom'.
    if ((data['nomTraitement'] == null ||
            '${data['nomTraitement']}'.trim().isEmpty) &&
        data['nom'] != null &&
        '${data['nom']}'.trim().isEmpty == false) {
      data['nomTraitement'] = data['nom'];
    }
    data.remove('nom');

    // Sans nomTraitement fourni, le traitement prend le nom du médicament.
    if (data['nomTraitement'] == null ||
        '${data['nomTraitement']}'.trim().isEmpty) {
      final med = await db.query(
        'medicaments',
        columns: ['nom'],
        where: 'id = ?',
        whereArgs: [data['medicament_id']],
        limit: 1,
      );
      if (med.isNotEmpty) data['nomTraitement'] = med.first['nom'];
    }

    return await db.insert('traitements', data);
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

  DateTime? _parseDateFr(String? s) {
    if (s == null || s.isEmpty) return null;
    final p = s.split('/');
    if (p.length != 3) return null;
    final j = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final a = int.tryParse(p[2]);
    if (j == null || m == null || a == null) return null;
    return DateTime(a, m, j);
  }

  DateTime _construireDatePrevue(String heurePrise, DateTime jour) {
    final parts = heurePrise.split(':');

    if (parts.length != 2) {
      return DateTime(jour.year, jour.month, jour.day);
    }

    final hh = int.tryParse(parts[0]) ?? 0;
    final mm = int.tryParse(parts[1]) ?? 0;

    return DateTime(jour.year, jour.month, jour.day, hh, mm);
  }

  /// Si on valide juste après minuit une dose du soir, c'est celle d'hier.
  DateTime _datePrevuePourValidation(String heurePrise, DateTime maintenant) {
    var prevue = _construireDatePrevue(heurePrise, maintenant);
    if (prevue.difference(maintenant).inHours >= 12) {
      prevue = prevue.subtract(const Duration(days: 1));
    }
    return prevue;
  }

  String _statutSelonRetard(DateTime prevue, DateTime maintenant) {
    final retard = maintenant.difference(prevue).inMinutes;
    return retard > toleranceALHeureMinutes ? 'RETARD' : 'PRIS';
  }

  // ==========================================
  // ENREGISTRER UNE PRISE
  // ==========================================

  Future<bool> validerPrise({
    required int traitementId,
    String statut = 'PRIS',
    int? tempsRetardMax,
  }) async {
    final db = await instance.database;
    final delai = tempsRetardMax ?? delaiMaxMinutes;

    return await db.transaction((txn) async {
      final traitements = await txn.query(
        'traitements',
        where: 'id = ?',
        whereArgs: [traitementId],
      );

      if (traitements.isEmpty) {
        debugPrint('validerPrise: traitementId=$traitementId introuvable');
        return false;
      }

      final traitement = traitements.first;
      final medicamentId = traitement['medicament_id'] as int;
      final heurePrise = (traitement['heure_prise'] ?? '').toString();

      final maintenant = DateTime.now();
      final datePrevue = _datePrevuePourValidation(heurePrise, maintenant);
      final prevueIso = datePrevue.toIso8601String();

      final existantes = await txn.query(
        'prises_log',
        where: 'traitement_id = ? AND date_prevue = ?',
        whereArgs: [traitementId, prevueIso],
        limit: 1,
      );

      // Déjà prise : rien à faire.
      // Déjà marquée MANQUE : on la corrige (prise tardive).
      final bool etaitManquee =
          existantes.isNotEmpty &&
          '${existantes.first['statut']}'.toUpperCase() == 'MANQUE';

      if (existantes.isNotEmpty && !etaitManquee) {
        debugPrint(
          'validerPrise: prise déjà enregistrée '
          '(${existantes.first['statut']}) pour traitementId=$traitementId',
        );
        return false;
      }

      var normalized = statut.toUpperCase();

      if (normalized == 'PRIS' || normalized == 'VALIDE') {
        normalized = _statutSelonRetard(datePrevue, maintenant);
      }
      if (normalized == 'EN_RETARD') normalized = 'RETARD';
      if (etaitManquee && normalized == 'PRIS') normalized = 'RETARD';

      final consommeStock = normalized == 'PRIS' || normalized == 'RETARD';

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
          debugPrint(
            'validerPrise: stock_actuel <= 0 ou '
            'medicamentId=$medicamentId introuvable',
          );
          return false;
        }
      }

      if (etaitManquee) {
        await txn.update(
          'prises_log',
          {'date_heure': maintenant.toIso8601String(), 'statut': normalized},
          where: 'id = ?',
          whereArgs: [existantes.first['id']],
        );
        return true;
      }

      final logId = await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': maintenant.toIso8601String(),
        'date_prevue': prevueIso,
        'statut': normalized,
        'temps_retard_max': delai,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      if (logId == 0) {
        if (consommeStock) {
          await txn.rawUpdate(
            'UPDATE medicaments SET stock_actuel = stock_actuel + 1 '
            'WHERE id = ?',
            [medicamentId],
          );
        }
        return false;
      }

      return true;
    });
  }

  // ==========================================
  // ENREGISTRER UNE DOSE MANQUEE
  // ==========================================

  /// Retourne true seulement si la dose vient d'être marquée manquée
  /// (donc une seule fois : sert aussi à n'envoyer le SMS qu'une fois).
  Future<bool> enregistrerDoseManquee({
    required int traitementId,
    int? tempsRetardMax,
    DateTime? datePrevue,
  }) async {
    final db = await instance.database;
    final delai = tempsRetardMax ?? delaiMaxMinutes;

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

      final dejaEnregistree = await txn.query(
        'prises_log',
        where: 'traitement_id = ? AND date_prevue = ?',
        whereArgs: [traitementId, prevue.toIso8601String()],
        limit: 1,
      );

      if (dejaEnregistree.isNotEmpty) return false;

      final id = await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': DateTime.now().toIso8601String(),
        'date_prevue': prevue.toIso8601String(),
        'statut': 'MANQUE',
        'temps_retard_max': delai,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      return id != 0;
    });
  }

  /// Marque comme MANQUE toutes les doses passées sans prise enregistrée
  /// (utile si l'app/l'alarme n'a pas tourné). Retourne le nombre ajouté.
  Future<int> rattraperDosesManquees(
    int userId, {
    int? tempsRetardMax,
    int joursMax = 30,
  }) async {
    final db = await instance.database;
    final delai = tempsRetardMax ?? delaiMaxMinutes;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var ajoutees = 0;

    final lignes = await db.rawQuery(
      '''
      SELECT t.id AS traitement_id, t.heure_prise, t.cree_le,
             m.date_debut, m.date_fin
      FROM traitements t
      INNER JOIN medicaments m ON t.medicament_id = m.id
      WHERE m.user_id = ?
    ''',
      [userId],
    );

    await db.transaction((txn) async {
      for (final l in lignes) {
        final tid = l['traitement_id'] as int;
        final heure = '${l['heure_prise'] ?? ''}';
        final creeLe = DateTime.tryParse('${l['cree_le'] ?? ''}');
        if (creeLe == null) continue;

        final debut = _parseDateFr(l['date_debut']?.toString());
        final fin = _parseDateFr(l['date_fin']?.toString());

        for (var i = 0; i <= joursMax; i++) {
          final jour = today.subtract(Duration(days: i));
          if (debut != null && jour.isBefore(debut)) break;
          if (fin != null && jour.isAfter(fin)) continue;

          final prevue = _construireDatePrevue(heure, jour);
          if (prevue.isBefore(creeLe)) continue;

          final limite = prevue.add(
            Duration(minutes: delai + margeRattrapageMinutes),
          );
          if (now.isBefore(limite)) continue;

          final id = await txn.insert('prises_log', {
            'traitement_id': tid,
            'date_heure': prevue
                .add(Duration(minutes: delai))
                .toIso8601String(),
            'date_prevue': prevue.toIso8601String(),
            'statut': 'MANQUE',
            'temps_retard_max': delai,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);

          if (id != 0) ajoutees++;
        }
      }
    });

    return ajoutees;
  }

  // ==========================================
  // INSERTION GENERIQUE
  // ==========================================

  Future<int> insertPriseLog(
    int traitementId,
    String statut, {
    int? tempsRetardMax,
    DateTime? dateHeure,
  }) async {
    final db = await instance.database;
    final delai = tempsRetardMax ?? delaiMaxMinutes;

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
        'temps_retard_max': delai,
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

    try {
      await rattraperDosesManquees(userId);
    } catch (e) {
      debugPrint('Erreur rattrapage doses manquées: $e');
    }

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
        t.nomTraitement AS traitement_nom,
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
