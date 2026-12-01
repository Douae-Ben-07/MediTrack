//importer la bibliotheque ML Kit (lecture du texte dans une image)
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  //objet qui lit texte
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  //recoit le chemin de la photo, retourne les infos ou null
  Future<Map<String, String?>?> scanOrdonnance(String imagePath) async {
    try {
      //preparer l'image pour ML Kit
      final image = InputImage.fromFilePath(imagePath);
      //analyser l'image et attendre le resultat
      final resultat = await _textRecognizer.processImage(image);
      //recuperer tout le texte detecte
      String texte = resultat.text;

      //si le texte est vide (sans les espaces)
      if (texte.trim().isEmpty) {
        return null; // saisie manuelle
      }

      String? nom = _chercher(
        texte,
        r'\b(parac[eé]tamol|doliprane|amoxicilline|ibuprof[eè]ne|om[eé]prazole|metformine)\b',
      );

      //chercher un nombre suivi d'une unite
      String? dosage = _chercher(texte, r'\b\d+([.,]\d+)?\s*(mg|µg|ml|g)\b');

      //chercher la frequence
      String? frequence = _chercher(
        texte,
        r'\d+\s*(fois|x)(\s*(par\s*|/\s*)jour)?|matin|midi|soir',
      );

      //si rien n'est trouve
      if (nom == null && dosage == null && frequence == null) {
        return null;
      }

      //retourner les resultats
      return {
        'nom': nom,
        'dosage': dosage,
        'frequence': frequence,
        'rawText': texte,
      };
    } catch (e) {
      //en cas d'erreur : l'afficher sans bloquer l'application
      print('Erreur OCR : $e');
      return null;
    }
  }

  //cherche un motif dans le texte
  String? _chercher(String texte, String motif) {
    //creer l'expression reguliere
    RegExp regex = RegExp(motif, caseSensitive: false);
    //retourner le 1ier resultat, ou null
    return regex.firstMatch(texte)?.group(0);
  }

  //liberer la memoire quand on a termine
  void dispose() {
    _textRecognizer.close();
  }
}
