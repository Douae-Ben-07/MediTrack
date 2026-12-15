import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/domain/models/prise_log_model.dart';

class PriseRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // Valider une prise
  // Décrémente le stock et enregistre la prise dans une transaction.
  // Le statut (PRIS / RETARD) est calculé par la base selon l'heure prévue.
  Future<bool> validerPrise({
    required int traitementId,
    int? tempsRetardMax,
  }) async {
    return await _dbHelper.validerPrise(
      traitementId: traitementId,
      tempsRetardMax: tempsRetardMax ?? 30,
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
    final rows = await _dbHelper.getHistoriqueCompletByUser(userId);

    // On garde l'ancien nom de colonne pour ne pas casser l'interface.
    return rows
        .map((r) => {...r, 'medicament_dosage': r['dosage']})
        .toList();
  }

  // Calculer le taux d'observance sur une période.
  Future<double> calculerTauxObservance(
    int userId, {
    int jours = 7,
  }) async {
    if (jours <= 0) {
      throw ArgumentError('Le nombre de jours doit être supérieur à 0.');
    }

    // Marque d'abord les doses oubliées, sinon le taux est trop optimiste.
    try {
      await _dbHelper.rattraperDosesManquees(userId);
    } catch (_) {}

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
        AND COALESCE(p.date_prevue, p.date_heure) >= ?
    ''', [userId, dateLimite]);

    final total = (res.first['total'] as int?) ?? 0;

    // Aucune donnée : observance non calculable.
    if (total == 0) return 0.0;

    final prisesEffectuees =
        (res.first['prises_effectuees'] as int?) ?? 0;

    return (prisesEffectuees / total) * 100.0;
  }
}