
import 'package:flutter/material.dart';
import 'package:meditrack/data/repositories/medicament_repository.dart';
import 'package:meditrack/data/repositories/prise_repository.dart';
import 'package:meditrack/domain/models/medicament_model.dart';
import 'package:meditrack/domain/models/prise_log_model.dart';
import 'package:meditrack/domain/models/traitement_model.dart';

class MedicamentProvider extends ChangeNotifier {
  final MedicamentRepository _medicamentRepository =
      MedicamentRepository();

  final PriseRepository _priseRepository = PriseRepository();

  List<MedicamentModel> _medicaments = [];
  List<MedicamentModel> _stockFaible = [];

  List<Map<String, dynamic>> _planning = [];
  List<Map<String, dynamic>> _historique = [];

  double _tauxObservance = 100.0;
  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  List<MedicamentModel> get medicaments => _medicaments;
  List<MedicamentModel> get stockFaible => _stockFaible;

  List<Map<String, dynamic>> get planning => _planning;
  List<Map<String, dynamic>> get historique => _historique;

  double get tauxObservance => _tauxObservance;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Charger toutes les données
  Future<void> loadAllData(
    int userId, {
    int joursObservance = 7,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _medicaments =
          await _medicamentRepository.getMedicamentsByUser(userId);

      _stockFaible =
          await _medicamentRepository.getMedicamentsStockFaible(userId);

      _planning =
          await _medicamentRepository.getPlanningComplet(userId);

      _historique =
          await _priseRepository.getHistoriqueUtilisateur(userId);

      _tauxObservance =
          await _priseRepository.calculerTauxObservance(
        userId,
        jours: joursObservance,
      );
    } catch (e) {
      _errorMessage = 'Erreur de chargement des données : $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Ajouter un médicament
  Future<bool> addMedicament(
    MedicamentModel medicament,
    int userId,
  ) async {
    try {
      await _medicamentRepository.addMedicament(medicament);
      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur ajout médicament : $e';
      notifyListeners();
      return false;
    }
  }

  // Modifier un médicament
  Future<bool> updateMedicament(
    MedicamentModel medicament,
    int userId,
  ) async {
    try {
      await _medicamentRepository.updateMedicament(medicament);
      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur mise à jour médicament : $e';
      notifyListeners();
      return false;
    }
  }

  // Supprimer un médicament
  Future<bool> deleteMedicament(
    int medicamentId,
    int userId,
  ) async {
    try {
      await _medicamentRepository.deleteMedicament(medicamentId);
      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur suppression médicament : $e';
      notifyListeners();
      return false;
    }
  }

  // Ajouter un traitement
  Future<bool> addTraitement(
    TraitementModel traitement,
    int userId,
  ) async {
    try {
      await _medicamentRepository.addTraitement(traitement);
      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur ajout traitement : $e';
      notifyListeners();
      return false;
    }
  }

  // Valider une prise
  Future<bool> validerPrise({
    required int traitementId,
    required int userId,
    int tempsRetardMax = 30,
  }) async {
    try {
      final success = await _priseRepository.validerPrise(
        traitementId: traitementId,
        tempsRetardMax: tempsRetardMax,
      );

      if (!success) {
        _errorMessage = 'Stock épuisé ou traitement introuvable.';
        notifyListeners();
        return false;
      }

      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur validation prise : $e';
      notifyListeners();
      return false;
    }
  }

  // Enregistrer un oubli ou un report
  Future<bool> enregistrerStatutPrise(
    PriseLogModel log,
    int userId,
  ) async {
    try {
      await _priseRepository.enregistrerStatutPrise(log);
      await loadAllData(userId);
      return true;
    } catch (e) {
      _errorMessage = 'Erreur enregistrement prise : $e';
      notifyListeners();
      return false;
    }
  }
}
