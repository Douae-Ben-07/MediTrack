// lib/services/pdf_export_service.dart


import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/database_helper.dart';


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

  final DateTime heurePrevue;

  final DateTime? heureValidation;

  const PdfPrise({
    required this.medicamentId,
    required this.heurePrevue,
    this.heureValidation,
  });
}

// -------------------------------------------------------------------
// Statistiques
// -------------------------------------------------------

class StatistiquesObservance {
  final int prevues;
  final int aLHeure;
  final int enRetard; 
  final int manquees;

  const StatistiquesObservance({
    required this.aLHeure,
    required this.enRetard,
    required this.manquees,
  }) : prevues = aLHeure + enRetard + manquees;

  int get validees => aLHeure + enRetard;

  double get tauxObservance =>
      prevues == 0 ? 0.0 : validees / prevues * 100;

  double get tauxPonctualite =>
      validees == 0 ? 0.0 : aLHeure / validees * 100;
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

  /// Langue du PDF : 'fr', 'en' ou 'ar' (langue choisie dans l'application).
  final String langue;

  const PdfExportService({
    this.policeNormale,
    this.policeGras,
    this.langue = 'fr',
  });

  _Txt get _t => _Txt(langue);
  bool get _rtl => langue == 'ar';

  //-------------- Calculs ------------------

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
    final finExclue =
        DateTime(dateFin.year, dateFin.month, dateFin.day + 1);

    if (!debut.isBefore(finExclue)) {
      throw ArgumentError('dateFin doit être postérieure ou égale à dateDebut');
    }

    final idsConnus = medicaments.map((m) => m.id).toSet();
    final retenues = prises.where((p) {
      final dansPeriode = !p.heurePrevue.isBefore(debut) &&
          p.heurePrevue.isBefore(finExclue);
      final echue = p.heureValidation != null ||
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
      for (final tr in ts) {
        traitements.add(tr);
        priseLogs.addAll(await helper.getPrisesByTraitement(tr['id'] as int));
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
      for (final tr in traitements) '${tr['id']}': tr,
    };

    final prises = <String, PdfPrise>{};
    final joursAvecLog = <String>{};
    final premierJourLog = <String, DateTime>{};

    for (final log in priseLogs) {
      final idTrait = '${log['traitement_id']}';
      final trait = traitementParId[idTrait];
      if (trait == null) continue;

      final evenement = _lireDate(log['date_heure']);
      final prevue = _lireDate(log['date_prevue']) ??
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
        heureValidation: validee ? (evenement ?? prevue) : null,
      );

      final cle = '$idTrait|${prevue.toIso8601String()}';
      if (prises[cle]?.heureValidation != null) continue; 
      prises[cle] = prise;
    }

    final absentes = <PdfPrise>[];
    for (final tr in traitements) {
      final idTrait = '${tr['id']}';
      final med = medParId['${tr['medicament_id']}'];
      final heure = _lireHeure(tr['heure_prise']);
      if (med == null || heure == null) continue;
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
          absentes.add(PdfPrise(
            medicamentId: '${tr['medicament_id']}',
            heurePrevue:
                DateTime(jour.year, jour.month, jour.day, heure.$1, heure.$2),
          ));
        }
        jour = DateTime(jour.year, jour.month, jour.day + 1);
      }
    }

    final idsSuivis = {for (final tr in traitements) '${tr['medicament_id']}'};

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
        evenement.year, evenement.month, evenement.day, heure.$1, heure.$2);
  }

  String _formatDosage(Object? dosage, Object? forme) {
    return ['${dosage ?? ''}'.trim(), '${forme ?? ''}'.trim()]
        .where((x) => x.isNotEmpty)
        .join(' - ');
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
        enRetard++;
      }
    }

    return StatistiquesObservance(
      aLHeure: aLHeure,
      enRetard: enRetard,
      manquees: manquees,
    );
  }

  //----------------- API publique ---------------

  Future<Uint8List> genererPdf(BilanObservance bilan) async {
    final normale = policeNormale;
    final gras = policeGras;

    pw.ThemeData? theme;
    if (normale != null) {
      theme = pw.ThemeData.withFont(
        base: pw.Font.ttf(normale),
        bold: pw.Font.ttf(gras ?? normale),
      );
    } else if (_rtl) {
      try {
        final base = await PdfGoogleFonts.notoNaskhArabicRegular();
        final bold = await PdfGoogleFonts.notoNaskhArabicBold();
        final latin = await PdfGoogleFonts.notoSansRegular();
        theme = pw.ThemeData.withFont(
          base: base,
          bold: bold,
          fontFallback: [latin],
        );
      } catch (e) {
        return PdfExportService(langue: 'fr').genererPdf(bilan);
      }
    }

    final doc = pw.Document(title: _t.titre, theme: theme);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: _rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        margin: const pw.EdgeInsets.all(36),
        maxPages: 100,
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'MediTrack - ${_t.page} ${context.pageNumber}/${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: _gris),
          ),
        ),
        build: (context) => [
          _entete(bilan),
          _titreSection(_t.s1),
          _resume(bilan.global),
          pw.NewPage(freeSpace: 220),
          _titreSection(_t.s2),
          _graphique(bilan.global),
          pw.NewPage(freeSpace: 110),
          _titreSection(_t.s3),
          _tableau(bilan.parMedicament),
          pw.SizedBox(height: 20),
          _qrCode(bilan),
        ],
      ),
    );

    return doc.save();
  }

  Future<void> apercu(BilanObservance bilan) async {
    final bytes = await genererPdf(bilan);
    await Printing.layoutPdf(
      name: _nomFichier(bilan),
      onLayout: (_) async => bytes,
    );
  }

  Future<void> partager(BilanObservance bilan) async {
    final bytes = await genererPdf(bilan);
    await Printing.sharePdf(bytes: bytes, filename: _nomFichier(bilan));
  }

  String resumeTexte(BilanObservance bilan) =>
      'Patient: ${bilan.nomPatient} | '
      'Observance: ${_pourcent(bilan.global.tauxObservance)} | '
      'Ponctualité: ${_pourcent(bilan.global.tauxPonctualite)} | '
      'Période: ${_periode(bilan)}';

  //------------ Widgets ----------------------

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
            _t.titre,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(_texte('${_t.patient} : ${bilan.nomPatient}'), style: blanc),
          pw.Text('${_t.periode} : ${_periode(bilan)}', style: blanc),
          pw.Text(
            '${_t.genere} : ${_date(bilan.dateGeneration)} ${_t.a} '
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
                  _t.tauxObs,
                  s.tauxObservance,
                  _t.detailObs(s.validees, s.prevues),
                  s.prevues > 0,
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _carteTaux(
                  _t.tauxPonct,
                  s.tauxPonctualite,
                  _t.detailPonct(s.aLHeure, s.validees),
                  s.validees > 0,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _t.legende,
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
        ? _t.aucuneDonnee
        : taux >= 80
            ? _t.bon
            : taux >= 50
                ? _t.moyen
                : _t.faible;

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
          pw.Text(
            niveau,
            style: pw.TextStyle(
              color: couleur,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text(detail,
              style: const pw.TextStyle(fontSize: 9, color: _gris)),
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
          pw.Text('$valeur',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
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
          barre(_t.alHeure, s.aLHeure, _vert),
          barre(_t.enRetard, s.enRetard, _orange),
          barre(_t.manquees, s.manquees, _rouge),
        ],
      ),
    );
  }

  pw.Widget _tableau(List<StatistiquesMedicament> lignes) {
    if (lignes.isEmpty) {
      return pw.Text(_t.aucunMed);
    }

    return pw.TableHelper.fromTextArray(
      headers: [
        _t.nom,
        _t.dosage,
        _t.prisesPrevues,
        _t.prisesValidees,
        _t.taux,
      ],
      data: [
        for (final l in lignes)
          [
            _texte(l.medicament.nom),
            _texte(l.medicament.dosage),
            '${l.stats.prevues}',
            '${l.stats.validees}',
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
              _t.qrLabel,
              style: const pw.TextStyle(fontSize: 8, color: _gris),
            ),
          ],
        ),
      );

  //---------------- Outils-------------------------

  PdfColor _couleur(double taux) {
    if (taux >= 80) return _vert;
    if (taux >= 50) return _orange;
    return _rouge;
  }

  String _pourcent(double v) =>
      '${((v * 10 + 1e-9).floor() / 10).toStringAsFixed(1)}%';

  String _texte(String s) {
    if (policeNormale != null || _rtl) return s;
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



class _Txt {
  final String l;
  const _Txt(this.l);

  String _c(String fr, String en, String ar) =>
      l == 'ar' ? ar : (l == 'en' ? en : fr);

  String get titre => _c("Bilan d'Observance - MediTrack",
      'Adherence Report - MediTrack', 'تقرير الالتزام بالدواء - MediTrack');
  String get patient => _c('Patient', 'Patient', 'المريض');
  String get periode => _c('Période', 'Period', 'الفترة');
  String get genere => _c('Généré le', 'Generated on', 'تاريخ الإنشاء');
  String get a => _c('à', 'at', 'الساعة');
  String get page => _c('Page', 'Page', 'صفحة');
  String get s1 => _c('1. Résumé', '1. Summary', '1. الملخص');
  String get s2 => _c('2. Répartition des prises', '2. Dose breakdown',
      '2. توزيع الجرعات');
  String get s3 => _c('3. Détail par médicament', '3. Details by medication',
      '3. التفاصيل حسب الدواء');
  String get tauxObs => _c("Taux d'Observance Global", 'Overall Adherence Rate',
      'نسبة الالتزام الإجمالية');
  String get tauxPonct =>
      _c('Taux de Ponctualité', 'Punctuality Rate', 'نسبة الالتزام بالوقت');
  String detailObs(int v, int p) => _c('$v validées / $p prévues',
      '$v taken / $p scheduled', '$v مأخوذة من أصل $p مقررة');
  String detailPonct(int a, int v) => _c('$a à ±30 min / $v validées',
      '$a within ±30 min / $v taken', '$a ضمن ±30 دقيقة من أصل $v مأخوذة');
  String get legende => _c(
      'Vert : 80 % et plus   |   Orange : 50 % à moins de 80 %   |   '
          'Rouge : moins de 50 %',
      'Green: 80 % and above   |   Orange: 50 % to under 80 %   |   '
          'Red: under 50 %',
      'أخضر: 80 % فما فوق   |   برتقالي: من 50 % إلى أقل من 80 %   |   '
          'أحمر: أقل من 50 %');
  String get aucuneDonnee => _c('Aucune donnée', 'No data', 'لا توجد بيانات');
  String get bon => _c('Bon', 'Good', 'جيد');
  String get moyen => _c('Moyen', 'Average', 'متوسط');
  String get faible => _c('Faible', 'Low', 'ضعيف');
  String get alHeure => _c("À l'heure", 'On time', 'في الوقت');
  String get enRetard => _c('En retard', 'Late', 'متأخرة');
  String get manquees => _c('Manquées', 'Missed', 'فائتة');
  String get aucunMed => _c('Aucun médicament enregistré.',
      'No medication recorded.', 'لا توجد أدوية مسجلة.');
  String get nom => _c('Nom', 'Name', 'الاسم');
  String get dosage => _c('Dosage', 'Dosage', 'الجرعة');
  String get prisesPrevues =>
      _c('Prises prévues', 'Scheduled doses', 'الجرعات المقررة');
  String get prisesValidees =>
      _c('Prises validées', 'Doses taken', 'الجرعات المأخوذة');
  String get taux => _c('Taux', 'Rate', 'النسبة');
  String get qrLabel => _c('Scanner pour obtenir le résumé du bilan',
      'Scan to get the report summary', 'امسح للحصول على ملخص التقرير');
}