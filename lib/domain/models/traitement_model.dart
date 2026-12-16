/// Modèle représentant un traitement (horaire de prise d'un médicament).
class TraitementModel {
  /// Identifiant unique en base (null si le traitement n'est pas encore inséré).
  final int? id;

  /// Identifiant du médicament associé (clé étrangère vers `medicaments.id`).
  final int medicamentId;

  /// Nom du traitement (facultatif : par défaut, reprend le nom du médicament).
  final String? nomTraitement;

  /// Heure de prise au format "HH:mm" (ex: "08:30").
  final String heurePrise;

  /// Fréquence de prise (ex: "1x/jour", "2x/jour", "toutes les 8h"...).
  final String frequence;

  /// Date de création du traitement au format ISO 8601 (ex: "2025-01-15T10:30:00").
  final String? creeLe;

  /// Constructeur principal.
  TraitementModel({
    this.id,
    required this.medicamentId,
    this.nomTraitement,
    required this.heurePrise,
    required this.frequence,
    this.creeLe,
  });

  /// Convertit le modèle en `Map` pour l'insertion/mise à jour SQLite.
  Map<String, dynamic> toMap() {
    return {
      // On n'inclut `id` que s'il existe (sinon SQLite l'auto-incrémente).
      if (id != null) 'id': id,
      'medicament_id': medicamentId,
      'nomTraitement': nomTraitement,
      'heure_prise': heurePrise,
      'frequence': frequence,
      'cree_le': creeLe,
    };
  }

  /// Crée un `TraitementModel` à partir d'une ligne SQLite (Map).
  factory TraitementModel.fromMap(Map<String, dynamic> map) {
    return TraitementModel(
      id: map['id'] as int?,
      medicamentId: map['medicament_id'] as int,
      nomTraitement: map['nomTraitement'] as String?,
      heurePrise: map['heure_prise'] as String,
      frequence: map['frequence'] as String,
      creeLe: map['cree_le'] as String?,
    );
  }

  /// Retourne une copie du modèle avec certaines valeurs modifiées.
  TraitementModel copyWith({
    int? id,
    int? medicamentId,
    String? nomTraitement,
    String? heurePrise,
    String? frequence,
    String? creeLe,
  }) {
    return TraitementModel(
      id: id ?? this.id,
      medicamentId: medicamentId ?? this.medicamentId,
      nomTraitement: nomTraitement ?? this.nomTraitement,
      heurePrise: heurePrise ?? this.heurePrise,
      frequence: frequence ?? this.frequence,
      creeLe: creeLe ?? this.creeLe,
    );
  }

  /// Représentation texte (utile pour le debug).
  @override
  String toString() {
    return 'TraitementModel(id: $id, medicamentId: $medicamentId, '
        'nomTraitement: $nomTraitement, heurePrise: $heurePrise, '
        'frequence: $frequence, creeLe: $creeLe)';
  }
}