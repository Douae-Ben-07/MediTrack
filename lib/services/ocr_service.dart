// lib/services/ocr_service.dart

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  // Médicaments courants (sans accents, en minuscules).
  static const List<String> _medicaments = [
    'paracetamol', 'doliprane', 'dafalgan', 'efferalgan', 'panadol',
    'ibuprofene', 'brufen', 'advil', 'nurofen', 'algifen',
    'aspirine', 'kardegic', 'aspegic',
    'amoxicilline', 'augmentin', 'clamoxyl', 'amoxil', 'co-amoxiclav',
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
  ];

  static final RegExp _dosage = RegExp(
    r'\b\d+(?:[.,]\d+)?\s*(?:mg|mcg|\u00b5g|µg|ml|ui|iu|g|gr)\b',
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

      final nom = _chercherMedicament(sansAccent) ?? _nomAvantDosage(texte);
      final dosage = _dosage.firstMatch(texte)?.group(0);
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