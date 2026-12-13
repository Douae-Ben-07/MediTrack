import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

//get database
  Future<Database> get database async{
    if(_database != null) return _database!;
    _database = await _initDB('meditrack.db');
    return _database!;
  }

//initialiser database
  Future<Database> _initDB(String filePath) async{
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async{
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB
    );
  }

//creation tables
  Future<void> _createDB(Database db, int version) async{
    //Activer les cles etrangeres SQLite
    await db.execute('PRAGMA foreign_keys = ON');

    //Table utilisateurs (authentificaton)
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        nom_complet TEXT
      )
    ''');

    //table des medicaments
    await db.execute('''
      CREATE TABLE medicaments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        nom TEXT NOT NULL,
        dosage TEXT NOT NULL,
        forme TEXT NOT NULL,
        stock_actuel INTEGER NOT NULL,
        stock_seuil INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    //table des traitements programmés
    await db.execute('''
      CREATE TABLE traitements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicament_id INTEGER NOT NULL,
        heure_prise TEXT NOT NULL,
        frequence TEXT NOT NULL,
        FOREIGN KEY (medicament_id) REFERENCES medicaments (id) ON DELETE CASCADE
      )
    ''');

    //table d'historique des prises (observance)
    await db.execute('''
      CREATE TABLE prises_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        traitement_id INTEGER NOT NULL,
        date_heure TEXT NOT NULL,
        statut TEXT NOT NULL,
        temps_retard_max INTEGER DEFAULT 30,
        FOREIGN KEY (traitement_id) REFERENCES traitements (id) ON DELETE CASCADE
      )
    ''');
  }

  //  AUTHENTIFICATION
  //inscription(register)
  Future<int> registerUser(String username, String password, {String? nomComplet}) async{
    final db = await instance.database;
    return await db.insert('users', {
      'username': username,
      'password': password, //hashage simple
      'nom_complet': nomComplet ?? username
    });
  }

  //connexion (Login)
  Future<Map<String, Object?>?> loginUser( String username, String password) async {
    final db = await instance.database;
    final res = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password]
    );
    if(res.isNotEmpty){
      return res.first;
    }
    return null;
  }

  //Medicament & stocks
  Future<int> insertMedicament(Map<String, dynamic> row) async{
    final db = await instance.database;
    return await db.insert('medicaments', row);
  }

  Future<List<Map<String, Object?>>> getMedicamentsByUser(int userId) async {
  final db = await instance.database;

  return await db.query(
    'medicaments',
    where: 'user_id = ?',
    whereArgs: [userId],
  );
}

  //decrementer le stock -1 lors de la validation d'une prise
  Future<int> decrementStock(int medicamentId) async{
    final db = await instance.database;
    return await db.rawUpdate('''
      UPDATE medicaments
      SET stock_actuel = stock_actuel - 1
      WHERE id = ? AND stock_actuel > 0
    ''', [medicamentId]);
  }

  //Enregistrer une prise validee
  Future<int> insertPriseLog(int traitementId, String statut, {int tempsRetardMax = 30})async{
    final db = await instance.database;
    return await db.insert('prises_log', {
      'traitement_id': traitementId,
      'date_heure': DateTime.now().toIso8601String(),
      'statut': statut,
      'temps_retard_max': tempsRetardMax
    });
  }

  //modifier un medicament(nom, dosage, stock..)
  Future<int> updateMedicament(Map<String, dynamic> row) async{
    final db = await instance.database;
    return await db.update(
      'medicaments',
      row,
      where: 'id = ?',
      whereArgs: [row['id']]
    );
  }

  //Supprimer un medicament
  Future<int> deleteMedicament(int id) async{
    final db = await instance.database;
    return await db.delete('medicaments', where: 'id = ?', whereArgs: [id]);
  }

  //Traitements
  Future<int> insertTraitement(Map<String, dynamic> row) async{
    final db = await instance.database;
    return await db.insert('traitements',row);
  }

  Future<List> getTraitementsByMedicament(int medicamentId) async{
    final db = await instance.database;
    return await db.query(
      'traitements',
      where: 'medicament_id = ?',
      whereArgs: [medicamentId]
    );
  }

  Future<int> deleteTraitement(int id) async{
    final db = await instance.database;
    return await db.delete('traitements', where: 'id = ?', whereArgs: [id]);
  }

  //Historique prises
  Future<List> getPrisesByTraitement(int traitementId) async{
    final db = await instance.database;
    return await db.query(
      'prises_log',
      where: 'traitement_id = ?',
      whereArgs: [traitementId],
      orderBy: 'date_heure DESC'
    );
  }

  //Recuperer tout l'historique d'un utilisateur (pour ecran historique & Export PDF)
  Future<List> getHistoriqueCompletByUser(int userId) async{
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT p.id, p.traitement_id, p.date_heure, p.statut, p.temps_retard_max,
             m.nom AS medicament_nom, m.dosage, t.heure_prise
      FROM prises_log p 
      INNER JOIN traitements t ON p.traitement_id = t.id
      INNER JOIN medicaments m ON t.medicament_id= m.id
      WHERE m.user_id = ?
      ORDER BY p.date_heure DESC
    ''', [userId]);
  }

  //Validation securisee d'une prise (Transaction : decremente stock + log prise)
  Future<bool> validerPrise({required int traitementId, int tempsRetardMax = 30}) async{
    final db = await instance.database;
    return await db.transaction((txn) async{
      final traitements =await txn.query(
        'traitements',
        where: 'id= ?',
        whereArgs: [traitementId]
      );
      if (traitements.isEmpty) return false;
      final medicamentId = traitements.first['medicament_id'] as int;
      final updated = await txn.rawUpdate('''
        UPDATE medicaments
        SET stock_actuel = stock_actuel - 1
        WHERE id = ? AND stock_actuel > 0
      ''', [medicamentId]);
      if (updated == 0) return false;
      await txn.insert('prises_log', {
        'traitement_id': traitementId,
        'date_heure': DateTime.now().toIso8601String(),
        'statut': 'PRIS',
        'temps_retard_max': tempsRetardMax
      });
      return true;
    });
  }

  //Recuperer les medicaments dont le stock atteint le seuil d'alerte
  Future<List> getMedicamentsStockFaible(int userId) async{
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT * FROM medicaments
      WHERE user_id = ? AND stock_actuel <= stock_seuil
  ''', [userId]);
  }

  Future<void> close() async{
    final db = await instance.database;
    db.close();
    _database = null;
  }
}