// lib/services/ocr_service.dart

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  //medicaments courants (sans accents  en minuscules)
  static const List<String> _medicaments = [
    'paracetamol', 'doliprane', 'dafalgan', 'efferalgan', 'panadol',
    'ibuprofene', 'brufen', 'advil', 'nurofen', 'algifen',
    'aspirine', 'kardegic', 'aspegic',
    'amoxicilline', 'amoxicillin', 'augmentin', 'clamoxyl', 'amoxil',
    'co-amoxiclav', 'ecoclav', 'clavamox', 'ciblor', 'amoxypen',
    'azithromycine', 'zithromax', 'azitro',
    'ciprofloxacine', 'ciprolon', 'ciflox',
    'metronidazole', 'flagyl',
    'clindamycine', 'dalacine',
    'omeprazole', 'mopral', 'lansoprazole', 'lanzor', 'esomeprazole',
    'inexium', 'pantoprazole', 'controloc',
    'spasfon', 'phloroglucinol', 'debridat',
    'metformine', 'glucophage', 'stagid', 'glucovance',
    'insuline', 'lantus', 'novorapid', 'humalog', 'mixtard',
    'levothyrox', 'euthyrox',
    'ramipril', 'triatec', 'perindopril', 'coversyl',
    'amlodipine', 'amlopin', 'amlor',
    'bisoprolol', 'cardensiel', 'detensiel',
    'atorvastatine', 'tahor', 'simvastatine', 'zocor',
    'lasilix', 'furosemide', 'aldactone', 'spironolactone',
    'clopidogrel', 'plavix',
    'ventoline', 'salbutamol', 'seretide', 'symbicort',
    'singulair', 'montelukast',
    'voltarene', 'diclofenac', 'ketoprofene', 'profenid',
    'cortancyl', 'prednisone', 'solupred',
    'vitamine', 'vitamin', 'tardyferon', 'calcium',
    'magnesium', 'zinc', 'acide folique', 'speciafoldine',
    'ibuprofen', 'omeprazol', 'azithromycin', 'ciprofloxacin', 'metformin',
  ];

  static final Set<String> _connus = _medicaments.toSet();

  //Mots frequent sur une boite qui ne sont PAS le nom du medicament
  static const Set<String> _motsIgnores = {
    'comprime', 'comprimes', 'pellicule', 'pellicules', 'boite', 'gelule',
    'gelules', 'sachet', 'sachets', 'sirop', 'adulte', 'adultes', 'enfant',
    'enfants', 'nourrisson', 'pharmacie', 'laboratoire', 'laboratoires',
    'maroc', 'made', 'tablets', 'tablet', 'film', 'coated', 'antibiotique',
    'antibiotic', 'usage', 'voie', 'orale', 'oral', 'dosage', 'notice',
    'posologie', 'composition', 'ordonnance', 'conserver', 'contient',
    'suspension', 'solution', 'injectable', 'poudre',
    'sanofi', 'pfizer', 'novartis', 'bayer', 'merck', 'abbott', 'roche',
    'teva', 'mylan', 'sandoz', 'zentiva', 'sothema', 'cooper', 'pharma',
    'laprophan', 'marphar', 'galenica', 'biopharma', 'bottu', 'afric-phar',
    'generique', 'generic', 'liste', 'tableau', 'prix', 'lot', 'exp',
    'acid', 'acide', 'clavulanic', 'clavulanique', 'clavulanate',
  };

  static final RegExp _dosage = RegExp(
    r'\b\d+(?:[.,]\d+)?\s*(?:mg|mcg|\u00b5g|µg|ml|ui|iu|g|gr)\b',
    caseSensitive: false,
  );

  //Dosage compose: "1 g/125 mg", "500mg / 62,5 mg"..
  static final RegExp _dosageCompose = RegExp(
    r'\b\d+(?:[.,]\d+)?\s*(?:mg|mcg|\u00b5g|µg|ml|ui|iu|g|gr)\s*/\s*'
    r'\d+(?:[.,]\d+)?\s*(?:mg|mcg|\u00b5g|µg|ml|ui|iu|g|gr)\b',
    caseSensitive: false,
  );

  static final RegExp _frequence = RegExp(
    r'\d+\s*(?:fois|x)(?:\s*(?:par\s*|/\s*)jour)?|matin|midi|soir',
    caseSensitive: false,
  );

  Future<Map<String, String?>?> scanOrdonnance(String imagePath) async {
    try {
      final image = InputImage.fromFilePath(imagePath);
      final resultat = await _textRecognizer.processImage(image);
      final texte = resultat.text;

      debugPrint('OCR texte brut: ${texte.replaceAll('\n', ' | ')}');

      if (texte.trim().isEmpty) {
        return null;
      }

      final sansAccent = _sansAccents(texte);

      final nom = _nomParTaille(resultat) ??
          _chercherMedicament(sansAccent) ??
          _nomAvantDosage(texte);
      final dosage = _dosageCompose.firstMatch(texte)?.group(0) ??
          _dosage.firstMatch(texte)?.group(0);
      final frequence = _frequence.firstMatch(texte)?.group(0);

      if (nom == null && dosage == null && frequence == null) {
        return null;
      }

      return {
        'nom': nom,
        'dosage': dosage,
        'frequence': frequence,
        'rawText': texte,
      };
    } catch (e) {
      debugPrint('Erreur OCR : $e');
      return null;
    }
  }

  //Sur une boite le nom commercial est ecrit en GROS : on prend le mot le plus grand (hors mots courants)en preferant un nom connu s'il est presque aussi grand.
  String? _nomParTaille(RecognizedText r) {
    final cands = <MapEntry<String, double>>[];
    for (final bloc in r.blocks) {
      for (final ligne in bloc.lines) {
        final t = ligne.text
            .replaceAll(_dosage, ' ')
            .replaceAll(RegExp(r'\d+(?:[.,]\d+)?'), ' ')
            .replaceAll(RegExp(r'[^A-Za-z\u00c0-\u00ff\-\s]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (t.isEmpty || t.contains(' ')) continue;
        if (t.length < 4 || t.length > 20) continue;
        final n = _sansAccents(t).toLowerCase();
        if (_motsIgnores.contains(n)) continue;
        cands.add(MapEntry(t, ligne.boundingBox.height));
      }
    }
    if (cands.isEmpty) return null;

    cands.sort((a, b) => b.value.compareTo(a.value));
    final plusGrand = cands.first.value;

    for (final c in cands.take(5)) {
      final n = _sansAccents(c.key).toLowerCase();
      if (_connus.contains(n) && c.value >= plusGrand * 0.8) {
        return _majuscule(c.key);
      }
    }
    return _majuscule(cands.first.key);
  }

  String _majuscule(String s) =>
      s[0].toUpperCase() + s.substring(1).toLowerCase();

  String? _chercherMedicament(String texteSansAccent) {
    final minuscule = texteSansAccent.toLowerCase();
    final tries = List<String>.from(_medicaments)
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final m in tries) {
      if (RegExp('\\b${RegExp.escape(m)}\\b').hasMatch(minuscule)) {
        return m[0].toUpperCase() + m.substring(1);
      }
    }
    return null;
  }

  String? _nomAvantDosage(String texte) {
    final lignes = texte.split('\n');
    for (final ligne in lignes) {
      final m = _dosage.firstMatch(ligne);
      if (m == null) continue;

      final avant = ligne
          .substring(0, m.start)
          .replaceAll(RegExp(r'[^A-Za-z\u00c0-\u00ff\s\-]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (avant.length >= 3) {
        final mots = avant.split(' ');
        return mots
            .sublist(mots.length > 3 ? mots.length - 3 : 0)
            .join(' ');
      }
    }
    return null;
  }

  String _sansAccents(String s) {
    const avec = '\u00e0\u00e2\u00e4\u00e9\u00e8\u00ea\u00eb\u00ee\u00ef'
        '\u00f4\u00f6\u00f9\u00fb\u00fc\u00e7'
        '\u00c0\u00c2\u00c4\u00c9\u00c8\u00ca\u00cb\u00ce\u00cf'
        '\u00d4\u00d6\u00d9\u00db\u00dc\u00c7';
    const sans = 'aaaeeeeiioouuuc'
        'AAAEEEEIIOOUUUC';
    var r = s;
    for (var i = 0; i < avec.length; i++) {
      r = r.replaceAll(avec[i], sans[i]);
    }
    return r;
  }

  void dispose() {
    _textRecognizer.close();
  }
}