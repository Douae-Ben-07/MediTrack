
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/domain/models/medicament_model.dart';
import 'package:meditrack/domain/models/traitement_model.dart';

class MedicamentRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ==============================
  // GESTION DES MÉDICAMENTS
  // ==============================

  // Ajouter un médicament
  Future<int> addMedicament(MedicamentModel medicament) async {
    final db = await _dbHelper.database;

    return await db.insert(
      'medicaments',
      medicament.toMap(),
    );
  }

  // Récupérer tous les médicaments d'un utilisateur
  Future<List<MedicamentModel>> getMedicamentsByUser(int userId) async {
    final db = await _dbHelper.database;

    final maps = await db.query(
      'medicaments',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'nom ASC',
    );

    return maps.map((m) => MedicamentModel.fromMap(m)).toList();
  }

  // Mettre à jour un médicament
  Future<int> updateMedicament(MedicamentModel medicament) async {
    final db = await _dbHelper.database;

    if (medicament.id == null) {
      throw ArgumentError('ID du médicament obligatoire.');
    }

    return await db.update(
      'medicaments',
      medicament.toMap(),
      where: 'id = ?',
      whereArgs: [medicament.id],
    );
  }

  // Supprimer un médicament
  Future<int> deleteMedicament(int id) async {
    final db = await _dbHelper.database;

    return await db.delete(
      'medicaments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Récupérer les médicaments avec un stock faible
  Future<List<MedicamentModel>> getMedicamentsStockFaible(
    int userId,
  ) async {
    final maps = await _dbHelper.getMedicamentsStockFaible(userId);

    return maps.map((m) => MedicamentModel.fromMap(m)).toList();
  }

  // ==============================
  // GESTION DES TRAITEMENTS
  // ==============================

  // Ajouter un traitement
  Future<int> addTraitement(TraitementModel traitement) async {
    final db = await _dbHelper.database;

    return await db.insert(
      'traitements',
      traitement.toMap(),
    );
  }

  // Récupérer les traitements actifs d'un médicament
  Future<List<TraitementModel>> getTraitementsByMedicament(
    int medicamentId,
  ) async {
    final db = await _dbHelper.database;

    final maps = await db.query(
      'traitements',
      where: 'medicament_id = ? AND actif = 1',
      whereArgs: [medicamentId],
      orderBy: 'heure_prise ASC',
    );

    return maps.map((m) => TraitementModel.fromMap(m)).toList();
  }

  // Récupérer le planning complet d'un utilisateur
  Future<List<Map<String, dynamic>>> getPlanningComplet(
    int userId,
  ) async {
    final db = await _dbHelper.database;

    return await db.rawQuery('''
      SELECT
        t.id AS traitement_id,
        t.heure_prise,
        t.quantite_par_prise,
        t.frequence,
        t.actif,
        m.id AS medicament_id,
        m.nom,
        m.dosage,
        m.forme,
        m.stock_actuel,
        m.stock_seuil
      FROM traitements t
      INNER JOIN medicaments m
        ON t.medicament_id = m.id
      WHERE m.user_id = ?
        AND t.actif = 1
      ORDER BY t.heure_prise ASC
    ''', [userId]);
  }
}
