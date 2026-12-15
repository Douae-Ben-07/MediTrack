// lib/services/pdf_export_service.dart
//
// Génération du "Bilan d'Observance" PDF de MediTrack.
//
// pubspec.yaml :
//   dependencies:
//     pdf: ^3.11.0
//     printing: ^5.13.0

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/database_helper.dart';

// ---------------------------------------------------------------------------
// Modèles d'entrée (indépendants de la base : mapper les models de data/ ici)
// ---------------------------------------------------------------------------

class PdfMedicament {
  final String id;
  final String nom;
  final String dosage;

  const PdfMedicament({
    required this.id,
    required this.nom,
    required this.dosage,
  });
}

class PdfPrise {
  final String medicamentId;

  /// Heure prévue de la prise.
  final DateTime heurePrevue;

  /// Heure de validation par le patient, null si non validée.
  final DateTime? heureValidation;

  const PdfPrise({
    required this.medicamentId,
    required this.heurePrevue,
    this.heureValidation,
  });
}

// ---------------------------------------------------------------------------
// Statistiques
// ---------------------------------------------------------------------------

class StatistiquesObservance {
  final int prevues;
  final int aLHeure;
  final int enRetard; // validées hors de la fenêtre de ±30 min
  final int manquees;

  const StatistiquesObservance({
    required this.aLHeure,
    required this.enRetard,
    required this.manquees,
  }) : prevues = aLHeure + enRetard + manquees;

  int get validees => aLHeure + enRetard;

  /// Prises validées / prises prévues * 100 (0.0 si aucune prise prévue).
  double get tauxObservance => prevues == 0 ? 0.0 : validees / prevues * 100;

  /// Prises à ±30 min / prises validées * 100 (0.0 si aucune validée).
  double get tauxPonctualite => validees == 0 ? 0.0 : aLHeure / validees * 100;
}

class StatistiquesMedicament {
  final PdfMedicament medicament;
  final StatistiquesObservance stats;

  const StatistiquesMedicament(this.medicament, this.stats);
}

class BilanObservance {
  final String nomPatient;
  final DateTime dateDebut;
  final DateTime dateFin;
  final DateTime dateGeneration;
  final StatistiquesObservance global;
  final List<StatistiquesMedicament> parMedicament;

  const BilanObservance({
    required this.nomPatient,
    required this.dateDebut,
    required this.dateFin,
    required this.dateGeneration,
    required this.global,
    required this.parMedicament,
  });
}

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

class PdfExportService {
  /// Tolérance de ponctualité (borne incluse).
  static const Duration tolerance = Duration(minutes: 30);

  static const PdfColor _primaire = PdfColor.fromInt(0xFF1565C0);
  static const PdfColor _vert = PdfColor.fromInt(0xFF2E7D32);
  static const PdfColor _orange = PdfColor.fromInt(0xFFEF6C00);
  static const PdfColor _rouge = PdfColor.fromInt(0xFFC62828);
  static const PdfColor _gris = PdfColor.fromInt(0xFF757575);
  static const PdfColor _grisClair = PdfColor.fromInt(0xFFF2F4F7);

  /// Polices TTF optionnelles (recommandées pour les noms non latins).
  final ByteData? policeNormale;
  final ByteData? policeGras;

  const PdfExportService({this.policeNormale, this.policeGras});

  // ------------------------------ Calculs ----------------------------------

  /// Calcule le bilan. Les jours [dateDebut] et [dateFin] sont inclus.
  ///
  /// Une prise non validée dont la fenêtre de +30 min n'est pas encore
  /// écoulée est "en attente" : elle n'est comptée ni prévue ni manquée.
  BilanObservance calculerBilan({
    required String nomPatient,
    required DateTime dateDebut,
    required DateTime dateFin,
    required List<PdfMedicament> medicaments,
    required List<PdfPrise> prises,
    DateTime? maintenant,
  }) {
    final now = maintenant ?? DateTime.now();
    final debut = DateTime(dateDebut.year, dateDebut.month, dateDebut.day);
    final finExclue = DateTime(dateFin.year, dateFin.month, dateFin.day + 1);

    if (!debut.isBefore(finExclue)) {
      throw ArgumentError('dateFin doit être postérieure ou égale à dateDebut');
    }

    final idsConnus = medicaments.map((m) => m.id).toSet();
    final retenues = prises.where((p) {
      final dansPeriode =
          !p.heurePrevue.isBefore(debut) && p.heurePrevue.isBefore(finExclue);
      final echue =
          p.heureValidation != null ||
          now.isAfter(p.heurePrevue.add(tolerance));
      return dansPeriode && echue && idsConnus.contains(p.medicamentId);
    }).toList();

    return BilanObservance(
      nomPatient: nomPatient,
      dateDebut: debut,
      dateFin: dateFin,
      dateGeneration: now,
      global: _compter(retenues),
      parMedicament: [
        for (final m in medicaments)
          StatistiquesMedicament(
            m,
            _compter(retenues.where((p) => p.medicamentId == m.id)),
          ),
      ],
    );
  }

  /// Charge les données du patient depuis SQLite (DatabaseHelper) puis
  /// calcule le bilan.
  Future<BilanObservance> bilanDepuisBase({
    required int userId,
    required String nomPatient,
    required DateTime dateDebut,
    required DateTime dateFin,
    DatabaseHelper? db,
  }) async {
    final helper = db ?? DatabaseHelper.instance;

    final medicaments = await helper.getMedicamentsByUser(userId);
    final traitements = <Map<String, dynamic>>[];
    final priseLogs = <Map<String, dynamic>>[];

    for (final m in medicaments) {
      final ts = await helper.getTraitementsByMedicament(m['id'] as int);
      for (final t in ts) {
        traitements.add(t);
        priseLogs.addAll(await helper.getPrisesByTraitement(t['id'] as int));
      }
    }

    return calculerBilanDepuisTables(
      nomPatient: nomPatient,
      medicaments: medicaments,
      traitements: traitements,
      priseLogs: priseLogs,
      dateDebut: dateDebut,
      dateFin: dateFin,
    );
  }

  /// Calcule le bilan à partir des lignes brutes des tables de MediTrack :
  ///
  /// - medicaments : id, nom, dosage, forme, date_debut, date_fin
  /// - traitements : id, medicament_id, heure_prise ("HH:mm")
  /// - prises_log  : traitement_id, date_heure, date_prevue, statut
  ///
  /// Chaque traitement correspond à UNE prise par jour à `heure_prise`.
  /// Un jour sans ligne dans prises_log est compté "manqué" (une fois
  /// l'heure + 30 min dépassée), entre date_debut et date_fin du médicament.
  BilanObservance calculerBilanDepuisTables({
    required String nomPatient,
    required List<Map<String, Object?>> medicaments,
    required List<Map<String, Object?>> traitements,
    required List<Map<String, Object?>> priseLogs,
    required DateTime dateDebut,
    required DateTime dateFin,
    DateTime? maintenant,
  }) {
    final debutPeriode = _jour(dateDebut);
    final finPeriode = _jour(dateFin);

    final medParId = <String, Map<String, Object?>>{
      for (final m in medicaments) '${m['id']}': m,
    };
    final traitementParId = <String, Map<String, Object?>>{
      for (final t in traitements) '${t['id']}': t,
    };

    final prises = <String, PdfPrise>{};
    final joursAvecLog = <String>{};
    final premierJourLog = <String, DateTime>{};

    // 1. Prises réellement enregistrées dans prises_log.
    for (final log in priseLogs) {
      final idTrait = '${log['traitement_id']}';
      final trait = traitementParId[idTrait];
      if (trait == null) continue;

      final evenement = _lireDate(log['date_heure']);
      final prevue =
          _lireDate(log['date_prevue']) ??
          _datePrevueDepuis(evenement, trait['heure_prise']);
      if (prevue == null) continue;

      joursAvecLog.add('$idTrait|${_date(prevue)}');

      final jour = _jour(prevue);
      final premier = premierJourLog[idTrait];
      if (premier == null || jour.isBefore(premier)) {
        premierJourLog[idTrait] = jour;
      }

      final validee = _estValidee(log['statut']);
      final prise = PdfPrise(
        medicamentId: '${trait['medicament_id']}',
        heurePrevue: prevue,
        // PRIS / RETARD : validée à date_heure. MANQUE / en attente : null.
        heureValidation: validee ? (evenement ?? prevue) : null,
      );

      final cle = '$idTrait|${prevue.toIso8601String()}';
      if (prises[cle]?.heureValidation != null) continue; // garder la validée
      prises[cle] = prise;
    }

    // 2. Jours prévus par le traitement mais sans aucune ligne dans le log.
    final absentes = <PdfPrise>[];
    for (final t in traitements) {
      final idTrait = '${t['id']}';
      final med = medParId['${t['medicament_id']}'];
      final heure = _lireHeure(t['heure_prise']);
      if (med == null || heure == null) continue;

      // Sans date_debut, on part du premier jour enregistré : on ne compte
      // pas comme "manqué" une période où le traitement n'existait pas.
      final debutMed = _lireDate(med['date_debut']) ?? premierJourLog[idTrait];
      if (debutMed == null) continue;

      final finMed = _lireDate(med['date_fin']);

      var jour = _jour(debutMed).isAfter(debutPeriode)
          ? _jour(debutMed)
          : debutPeriode;
      final dernier = (finMed != null && _jour(finMed).isBefore(finPeriode))
          ? _jour(finMed)
          : finPeriode;

      while (!jour.isAfter(dernier)) {
        if (!joursAvecLog.contains('$idTrait|${_date(jour)}')) {
          absentes.add(
            PdfPrise(
              medicamentId: '${t['medicament_id']}',
              heurePrevue: DateTime(
                jour.year,
                jour.month,
                jour.day,
                heure.$1,
                heure.$2,
              ),
            ),
          );
        }
        jour = DateTime(jour.year, jour.month, jour.day + 1);
      }
    }

    // Seuls les médicaments qui ont un traitement sont listés.
    final idsSuivis = {for (final t in traitements) '${t['medicament_id']}'};

    return calculerBilan(
      nomPatient: nomPatient,
      dateDebut: dateDebut,
      dateFin: dateFin,
      medicaments: [
        for (final m in medicaments)
          if (idsSuivis.contains('${m['id']}'))
            PdfMedicament(
              id: '${m['id']}',
              nom: '${m['nom'] ?? ''}',
              dosage: _formatDosage(m['dosage'], m['forme']),
            ),
      ],
      prises: [...prises.values, ...absentes],
      maintenant: maintenant,
    );
  }

  /// PRIS / RETARD (et variantes) = validée. MANQUE ou autre = non validée.
  bool _estValidee(Object? statut) {
    final s = '${statut ?? ''}'
        .toUpperCase()
        .replaceAll('É', 'E')
        .replaceAll('È', 'E')
        .trim();
    return const {
      'PRIS',
      'PRISE',
      'VALIDE',
      'VALIDEE',
      'RETARD',
      'EN_RETARD',
    }.contains(s);
  }

  DateTime _jour(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Accepte ISO 8601 ("2026-12-13", "2026-12-13T08:00:00"), "dd/MM/yyyy",
  /// des millisecondes epoch ou un DateTime. Retourne null si illisible.
  DateTime? _lireDate(Object? v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);

    final texte = v.toString().trim();
    if (texte.isEmpty) return null;

    final iso = DateTime.tryParse(texte);
    if (iso != null) return iso.isUtc ? iso.toLocal() : iso;

    final m = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4})$')
        .firstMatch(texte);
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(3)!),
      int.parse(m.group(2)!),
      int.parse(m.group(1)!),
    );
  }

  /// Lit une heure "HH:mm" (ou "HH:mm:ss"). Retourne null si illisible.
  (int, int)? _lireHeure(Object? v) {
    if (v == null) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('$v'.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return null;
    return (h, min);
  }

  DateTime? _datePrevueDepuis(DateTime? evenement, Object? heurePrise) {
    final heure = _lireHeure(heurePrise);
    if (evenement == null || heure == null) return null;
    return DateTime(
      evenement.year,
      evenement.month,
      evenement.day,
      heure.$1,
      heure.$2,
    );
  }

  /// "500 mg" + "comprimé" -> "500 mg - comprimé".
  String _formatDosage(Object? dosage, Object? forme) {
    return [
      '${dosage ?? ''}'.trim(),
      '${forme ?? ''}'.trim(),
    ].where((x) => x.isNotEmpty).join(' - ');
  }

  StatistiquesObservance _compter(Iterable<PdfPrise> prises) {
    var aLHeure = 0;
    var enRetard = 0;
    var manquees = 0;

    for (final p in prises) {
      final validation = p.heureValidation;
      if (validation == null) {
        manquees++;
      } else if (validation.difference(p.heurePrevue).abs() <= tolerance) {
        aLHeure++;
      } else {
        // Hors fenêtre (en avance ou en retard) : classée "En retard".
        enRetard++;
      }
    }

    return StatistiquesObservance(
      aLHeure: aLHeure,
      enRetard: enRetard,
      manquees: manquees,
    );
  }

  // --------------------------- API publique --------------------------------

  /// Génère les octets du PDF.
  Future<Uint8List> genererPdf(BilanObservance bilan) async {
    final normale = policeNormale;
    final gras = policeGras;

    final doc = pw.Document(
      title: "Bilan d'Observance - MediTrack",
      theme: normale == null
          ? null
          : pw.ThemeData.withFont(
              base: pw.Font.ttf(normale),
              bold: pw.Font.ttf(gras ?? normale),
            ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        maxPages: 100,
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'MediTrack - Page ${context.pageNumber}/${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: _gris),
          ),
        ),
        build: (context) => [
          _entete(bilan),
          _titreSection('1. Résumé'),
          _resume(bilan.global),
          pw.NewPage(freeSpace: 220),
          _titreSection('2. Répartition des prises'),
          _graphique(bilan.global),
          pw.NewPage(freeSpace: 110),
          _titreSection('3. Détail par médicament'),
          // Enfant direct de MultiPage : le tableau peut s'étaler sur
          // plusieurs pages.
          _tableau(bilan.parMedicament),
          pw.SizedBox(height: 20),
          _qrCode(bilan),
        ],
      ),
    );

    return doc.save();
  }

  /// Ouvre l'aperçu système (impression / enregistrement).
  Future<void> apercu(BilanObservance bilan) async {
    final bytes = await genererPdf(bilan);
    await Printing.layoutPdf(
      name: _nomFichier(bilan),
      onLayout: (_) async => bytes,
    );
  }

  /// Ouvre la feuille de partage (envoi au médecin).
  Future<void> partager(BilanObservance bilan) async {
    final bytes = await genererPdf(bilan);
    await Printing.sharePdf(bytes: bytes, filename: _nomFichier(bilan));
  }

  /// Texte encodé dans le QR Code.
  String resumeTexte(BilanObservance bilan) =>
      'Patient: ${bilan.nomPatient} | '
      'Observance: ${_pourcent(bilan.global.tauxObservance)} | '
      'Ponctualité: ${_pourcent(bilan.global.tauxPonctualite)} | '
      'Période: ${_periode(bilan)}';

  // ------------------------------ Widgets ----------------------------------

  pw.Widget _entete(BilanObservance bilan) {
    const blanc = pw.TextStyle(color: PdfColors.white, fontSize: 11);

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _primaire,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            "Bilan d'Observance - MediTrack",
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(_texte('Patient : ${bilan.nomPatient}'), style: blanc),
          pw.Text('Période : ${_periode(bilan)}', style: blanc),
          pw.Text(
            'Généré le : ${_date(bilan.dateGeneration)} à '
            '${_deux(bilan.dateGeneration.hour)}:'
            '${_deux(bilan.dateGeneration.minute)}',
            style: blanc,
          ),
        ],
      ),
    );
  }

  pw.Widget _titreSection(String titre) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 20, bottom: 10),
    child: pw.Text(
      titre,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: _primaire,
      ),
    ),
  );

  pw.Widget _resume(StatistiquesObservance s) => pw.Column(
    children: [
      pw.Row(
        children: [
          pw.Expanded(
            child: _carteTaux(
              "Taux d'Observance Global",
              s.tauxObservance,
              '${s.validees} validées / ${s.prevues} prévues',
              s.prevues > 0,
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: _carteTaux(
              'Taux de Ponctualité',
              s.tauxPonctualite,
              '${s.aLHeure} à ±30 min / ${s.validees} validées',
              s.validees > 0,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Text(
        'Vert : 80 % et plus   |   Orange : 50 % à moins de 80 %   |   '
        'Rouge : moins de 50 %',
        style: const pw.TextStyle(fontSize: 8, color: _gris),
      ),
    ],
  );

  pw.Widget _carteTaux(
    String libelle,
    double taux,
    String detail,
    bool aDesDonnees,
  ) {
    final couleur = aDesDonnees ? _couleur(taux) : _gris;
    final niveau = !aDesDonnees
        ? 'Aucune donnée'
        : taux >= 80
        ? 'Bon'
        : taux >= 50
        ? 'Moyen'
        : 'Faible';

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: couleur, width: 2),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Text(libelle, style: const pw.TextStyle(fontSize: 11)),
          pw.SizedBox(height: 6),
          pw.Text(
            _pourcent(taux),
            style: pw.TextStyle(
              fontSize: 36,
              fontWeight: pw.FontWeight.bold,
              color: couleur,
            ),
          ),
          pw.SizedBox(height: 4),
          // Libellé en plus de la couleur : lisible en noir et blanc.
          pw.Text(
            niveau,
            style: pw.TextStyle(color: couleur, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(detail, style: const pw.TextStyle(fontSize: 9, color: _gris)),
        ],
      ),
    );
  }

  pw.Widget _graphique(StatistiquesObservance s) {
    final maximum = math.max(s.aLHeure, math.max(s.enRetard, s.manquees));

    pw.Widget barre(String libelle, int valeur, PdfColor couleur) {
      final hauteur = maximum == 0 ? 0.0 : 100.0 * valeur / maximum;
      return pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text(
            '$valeur',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Container(
            width: 60,
            height: math.max(hauteur, 1.0),
            color: couleur,
          ),
          pw.SizedBox(height: 4),
          pw.Text(libelle, style: const pw.TextStyle(fontSize: 10)),
        ],
      );
    }

    return pw.Container(
      height: 160,
      padding: const pw.EdgeInsets.all(10),
      color: _grisClair,
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          barre("À l'heure", s.aLHeure, _vert),
          barre('En retard', s.enRetard, _orange),
          barre('Manquées', s.manquees, _rouge),
        ],
      ),
    );
  }

  pw.Widget _tableau(List<StatistiquesMedicament> lignes) {
    if (lignes.isEmpty) {
      return pw.Text('Aucun médicament enregistré.');
    }

    return pw.TableHelper.fromTextArray(
      headers: ['Nom', 'Dosage', 'Prises prévues', 'Prises validées', 'Taux'],
      data: [
        for (final l in lignes)
          [
            _texte(l.medicament.nom),
            _texte(l.medicament.dosage),
            '${l.stats.prevues}',
            '${l.stats.validees}',
            // Pas de prise échue : "-" plutôt qu'un 0 % trompeur.
            l.stats.prevues == 0 ? '-' : _pourcent(l.stats.tauxObservance),
          ],
      ],
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
      ),
      headerDecoration: const pw.BoxDecoration(color: _primaire),
      oddRowDecoration: const pw.BoxDecoration(color: _grisClair),
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellPadding: const pw.EdgeInsets.all(5),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(1.6),
        3: const pw.FlexColumnWidth(1.6),
        4: const pw.FlexColumnWidth(1.2),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.center,
        4: pw.Alignment.center,
      },
    );
  }

  pw.Widget _qrCode(BilanObservance bilan) => pw.Center(
    child: pw.Column(
      children: [
        pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: resumeTexte(bilan),
          width: 100,
          height: 100,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Scanner pour obtenir le résumé du bilan',
          style: const pw.TextStyle(fontSize: 8, color: _gris),
        ),
      ],
    ),
  );

  // ------------------------------ Outils -----------------------------------

  PdfColor _couleur(double taux) {
    if (taux >= 80) return _vert;
    if (taux >= 50) return _orange;
    return _rouge;
  }

  /// Tronque à une décimale : 79,96 n'est jamais affiché "80.0%" en orange.
  String _pourcent(double v) =>
      '${((v * 10 + 1e-9).floor() / 10).toStringAsFixed(1)}%';

  /// Les polices PDF par défaut ne couvrent que le latin : sans police TTF,
  /// les caractères non pris en charge sont remplacés.
  String _texte(String s) {
    if (policeNormale != null) return s;
    return s
        .replaceAll('’', "'")
        .replaceAll('œ', 'oe')
        .replaceAll('Œ', 'OE')
        .replaceAll(RegExp(r'[^\x20-\x7E\xA0-\xFF\n]'), '?');
  }

  String _deux(int n) => n.toString().padLeft(2, '0');

  String _date(DateTime d) => '${_deux(d.day)}/${_deux(d.month)}/${d.year}';

  String _periode(BilanObservance b) =>
      '${_date(b.dateDebut)} - ${_date(b.dateFin)}';

  String _nomFichier(BilanObservance b) {
    final d = b.dateGeneration;
    return 'bilan_observance_${d.year}${_deux(d.month)}${_deux(d.day)}.pdf';
  }
}
