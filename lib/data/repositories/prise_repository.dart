
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/domain/models/prise_log_model.dart';

class PriseRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // Valider une prise
  // Décrémente le stock et enregistre la prise dans une transaction.
  Future<bool> validerPrise({
    required int traitementId,
    int tempsRetardMax = 30,
  }) async {
    return await _dbHelper.validerPrise(
      traitementId: traitementId,
      tempsRetardMax: tempsRetardMax,
    );
  }

  // Enregistrer un oubli ou un report manuellement.
  Future<int> enregistrerStatutPrise(PriseLogModel log) async {
    final db = await _dbHelper.database;

    return await db.insert(
      'prises_log',
      log.toMap(),
    );
  }

  // Récupérer l'historique des prises d'un utilisateur.
  Future<List<Map<String, dynamic>>> getHistoriqueUtilisateur(
    int userId,
  ) async {
    final db = await _dbHelper.database;

    return await db.rawQuery('''
      SELECT
        p.id,
        p.traitement_id,
        p.date_heure,
        p.statut,
        p.temps_retard_max,
        m.nom AS medicament_nom,
        m.dosage AS medicament_dosage,
        t.quantite_par_prise
      FROM prises_log p
      INNER JOIN traitements t
        ON p.traitement_id = t.id
      INNER JOIN medicaments m
        ON t.medicament_id = m.id
      WHERE m.user_id = ?
      ORDER BY p.date_heure DESC
    ''', [userId]);
  }

  // Calculer le taux d'observance sur une période.
  Future<double> calculerTauxObservance(
    int userId, {
    int jours = 7,
  }) async {
    if (jours <= 0) {
      throw ArgumentError('Le nombre de jours doit être supérieur à 0.');
    }

    final db = await _dbHelper.database;

    final dateLimite = DateTime.now()
        .subtract(Duration(days: jours))
        .toIso8601String();

    final res = await db.rawQuery('''
      SELECT
        COUNT(*) AS total,
        SUM(
          CASE
            WHEN p.statut = 'PRIS' THEN 1
            ELSE 0
          END
        ) AS prises_effectuees
      FROM prises_log p
      INNER JOIN traitements t
        ON p.traitement_id = t.id
      INNER JOIN medicaments m
        ON t.medicament_id = m.id
      WHERE m.user_id = ?
        AND p.date_heure >= ?
    ''', [userId, dateLimite]);

    final total = (res.first['total'] as int?) ?? 0;

    // Aucune donnée : observance non calculable.
    if (total == 0) return 0.0;

    final prisesEffectuees =
        (res.first['prises_effectuees'] as int?) ?? 0;

    return (prisesEffectuees / total) * 100.0;
  }
}
