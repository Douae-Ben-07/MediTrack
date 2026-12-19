import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sqflite/sqflite.dart';

import '../../../data/database_helper.dart';
import '../../notification/notification_screen.dart';
import '../../widgets/custom_button.dart' show SeniorModeController;
import '../medicaments/add_medicament_screen.dart'
    show MedicamentItem, MedicamentStore;
import '../medicaments/traitements_list_screen.dart'
    show
        TreatmentGroupViewData,
        TreatmentsListScreen,
        TreatmentMedicationUpdateCallback;
import '../../profil/profile_screen.dart';

const kBg = Color(0xFFEEF7F2);
const kGreen = Color(0xFF2F8F68);
const kGreenDark = Color(0xFF1F7A52);
const kRed = Color(0xFFE5484D);
const kAmber = Color(0xFFD98A1B);
const kChip = Color(0xFFE3ECE7);

enum PriseStatus { reussie, oubliee, enRetard }

class Prise {
  final DateTime date;
  final String medicament;
  final PriseStatus statut;

  const Prise({
    required this.date,
    required this.medicament,
    required this.statut,
  });
}

class HistoriqueScreen extends StatefulWidget {
  final List<Prise>? prises;
  final VoidCallback? onBack;

  final List<TreatmentGroupViewData> treatments;
  final VoidCallback? onAddTreatment;

  final Future<bool> Function(TreatmentGroupViewData treatment)?
  onDeleteTreatmentRequested;

  final Future<bool> Function(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
  )?
  onDeleteMedicationRequested;

  final TreatmentMedicationUpdateCallback? onUpdateMedicationRequested;

  const HistoriqueScreen({
    super.key,
    this.prises,
    this.onBack,
    this.treatments = const <TreatmentGroupViewData>[],
    this.onAddTreatment,
    this.onDeleteTreatmentRequested,
    this.onDeleteMedicationRequested,
    this.onUpdateMedicationRequested,
  });

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  PriseStatus? _filtre;

  @override
  void initState() {
    super.initState();

    if (widget.prises == null) {
      // force: true -> recharge toujours depuis la base (les prises validées
      // depuis l'alarme/notification n'passent pas par ce store).
      PriseStore.instance.load(force: true);
    }
  }

  // =========================================================
  // CHARGER LES MEDICAMENTS ET LES REGROUPER PAR TRAITEMENT
  // =========================================================

  Future<void> _openTreatments() async {
    try {
      // Charger les médicaments enregistrés dans la base de données.
      await MedicamentStore.instance.load(force: true);

      // Récupérer les médicaments actifs.
      final List<MedicamentItem> medications = MedicamentStore.instance.actifs;

      // Regrouper les médicaments selon leur nom de traitement.
      final Map<String, List<MedicamentItem>> grouped = {};
      final Map<String, String> treatmentNames = {};

      for (final medication in medications) {
        final treatmentName = medication.nomTraitement.trim();

        final key = treatmentName.isEmpty
            ? '__autres__'
            : treatmentName.toLowerCase();

        final displayName = treatmentName.isEmpty
            ? 'Autres traitements'
            : treatmentName;

        grouped.putIfAbsent(key, () => <MedicamentItem>[]);

        grouped[key]!.add(medication);

        treatmentNames.putIfAbsent(key, () => displayName);
      }

      // Construire les groupes qui seront affichés.
      final List<TreatmentGroupViewData> treatments = [];

      for (final entry in grouped.entries) {
        String? nextDose;

        for (final medication in entry.value) {
          final candidate =
              medication.prochainePrise ??
              (medication.heuresPrise.isNotEmpty
                  ? medication.heuresPrise.first
                  : null);

          if (candidate != null && candidate.isNotEmpty) {
            nextDose = candidate;
            break;
          }
        }

        treatments.add(
          TreatmentGroupViewData(
            id: entry.key,
            name: treatmentNames[entry.key]!,
            medications: entry.value,
            nextDoseTime: nextDose,
          ),
        );
      }

      if (!mounted) return;

      // Retourner à la page racine puis ouvrir Traitements.
      final navigator = Navigator.of(context);

      navigator.popUntil((route) => route.isFirst);

      navigator.push(
        MaterialPageRoute(
          builder: (_) => TreatmentsListScreen(
            treatments: treatments,
            onAddTreatment: widget.onAddTreatment,
            onDeleteRequested: widget.onDeleteTreatmentRequested,
            onDeleteMedicationRequested: widget.onDeleteMedicationRequested,
            onUpdateMedicationRequested: widget.onUpdateMedicationRequested,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement des traitements : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PriseStore.instance,
      builder: (context, _) {
        final source = widget.prises ?? PriseStore.instance.prises;

        final triees = [...source]..sort((a, b) => b.date.compareTo(a.date));

        final liste = _filtre == null
            ? triees
            : triees.where((p) => p.statut == _filtre).toList();

        return ValueListenableBuilder<bool>(
          valueListenable: SeniorModeController.isSenior,
          builder: (context, senior, _) {
            return Scaffold(
              backgroundColor: kBg,
              bottomNavigationBar: _bottomNav(senior),
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    senior ? 24 : 16,
                    senior ? 22 : 12,
                    senior ? 24 : 16,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              if (widget.onBack != null) {
                                widget.onBack!();
                              } else {
                                Navigator.of(context).maybePop();
                              }
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: 8,
                                top: 4,
                                bottom: 4,
                              ),
                              child: Icon(
                                Icons.arrow_back_ios_new,
                                color: kGreenDark,
                                size: senior ? 22 : 14,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'history_title'.tr(),
                              style: TextStyle(
                                fontSize: senior ? 32 : 20,
                                fontWeight: FontWeight.w700,
                                color: kGreenDark,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: senior ? 26 : 12),

                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _chip('filter_all'.tr(), null, senior),
                            _chip(
                              'filter_successful'.tr(),
                              PriseStatus.reussie,
                              senior,
                            ),
                            _chip(
                              'filter_missed'.tr(),
                              PriseStatus.oubliee,
                              senior,
                            ),
                            _chip(
                              'filter_late'.tr(),
                              PriseStatus.enRetard,
                              senior,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: senior ? 30 : 20),

                      Expanded(
                        child: liste.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.history,
                                      size: senior ? 90 : 55,
                                      color: kGreen,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'no_doses_to_display'.tr(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: senior ? 26 : 16,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: liste.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(height: senior ? 22 : 14),
                                itemBuilder: (_, i) =>
                                    PriseCard(prise: liste[i], senior: senior),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _chip(String label, PriseStatus? valeur, bool senior) {
    final actif = _filtre == valeur;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filtre = valeur),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: senior ? 22 : 14,
            vertical: senior ? 17 : 7,
          ),
          decoration: BoxDecoration(
            color: actif ? kGreenDark : kChip,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: senior ? 22 : 13,
              fontWeight: FontWeight.w700,
              color: actif ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomNav(bool senior) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            _navItem(Icons.home_outlined, 'home'.tr(), 0),
            _navItem(Icons.medication_outlined, 'medication'.tr(), 1),
            _navItem(Icons.calendar_month_outlined, 'history'.tr(), 2),
            _navItem(Icons.person_outline, 'profile'.tr(), 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = index == 2;

    return Expanded(
      child: InkWell(
        onTap: () async {
          if (selected) return;

          switch (index) {
            case 0:
              Navigator.of(context).popUntil((route) => route.isFirst);
              break;

            case 1:
              await _openTreatments();
              break;

            case 3:
              Navigator.of(context).popUntil((route) => route.isFirst);

              if (!mounted) return;

              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
              break;
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? kGreenDark : const Color(0xFF8C9691),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7.5,
                color: selected ? kGreenDark : const Color(0xFF8C9691),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 18,
              height: 2,
              decoration: BoxDecoration(
                color: selected ? kGreenDark : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PriseCard extends StatelessWidget {
  final Prise prise;
  final bool senior;

  const PriseCard({super.key, required this.prise, this.senior = false});

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    late final Color couleur;
    late final IconData icone;
    late final String texte;

    switch (prise.statut) {
      case PriseStatus.reussie:
        couleur = kGreen;
        icone = Icons.check;
        texte = 'dose_taken_status'.tr();
        break;

      case PriseStatus.oubliee:
        couleur = kRed;
        icone = Icons.close;
        texte = 'dose_missed_status'.tr();
        break;

      case PriseStatus.enRetard:
        couleur = kAmber;
        icone = Icons.priority_high;
        texte = 'dose_late_status'.tr();
        break;
    }

    final d = prise.date;

    final dateTxt =
        '${_two(d.day)}/${_two(d.month)} - ${_two(d.hour)}:${_two(d.minute)}';

    return Container(
      padding: EdgeInsets.all(senior ? 26 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: senior ? 34 : 18,
            backgroundColor: couleur,
            child: Icon(icone, color: Colors.white, size: senior ? 38 : 20),
          ),

          SizedBox(width: senior ? 22 : 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateTxt,
                  style: TextStyle(
                    fontSize: senior ? 26 : 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  prise.medicament,
                  style: TextStyle(
                    fontSize: senior ? 24 : 14,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Icon(icone, size: senior ? 27 : 13, color: couleur),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        texte,
                        style: TextStyle(
                          fontSize: senior ? 22 : 12,
                          fontWeight: FontWeight.w700,
                          color: couleur,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PriseStore extends ChangeNotifier {
  PriseStore._();

  static final PriseStore instance = PriseStore._();

  final List<Prise> _prises = [];
  bool _loaded = false;
  int? _loadedUserId;

  List<Prise> get prises => List.unmodifiable(_prises);

  int get nbReussies =>
      _prises.where((p) => p.statut == PriseStatus.reussie).length;

  int get nbTotal => _prises.length;

  int get tauxObservance =>
      _prises.isEmpty ? 0 : (nbReussies * 100 / _prises.length).round();

  Future<int> _resolveUserId(Database db) async {
    return MedicamentStore.instance.resolveActiveUserId(db);
  }

  void clearMemory() {
    _prises.clear();
    _loaded = false;
    _loadedUserId = null;
    notifyListeners();
  }

  PriseStatus _mapStatut(String raw) {
    final s = raw.toUpperCase();

    if (s == 'OUBLIE' || s == 'OUBLIEE' || s == 'MISSED' || s == 'MANQUE') {
      return PriseStatus.oubliee;
    }

    if (s == 'RETARD' || s == 'EN_RETARD' || s == 'LATE') {
      return PriseStatus.enRetard;
    }

    return PriseStatus.reussie;
  }

  String _toDbStatut(PriseStatus status) {
    switch (status) {
      case PriseStatus.reussie:
        return 'PRIS';

      case PriseStatus.oubliee:
        return 'MANQUE';

      case PriseStatus.enRetard:
        return 'RETARD';
    }
  }

  Future<void> load({bool force = false}) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;
      final userId = await _resolveUserId(db);

      // Ne jamais réutiliser l'historique chargé pour un autre compte.
      if (_loaded && !force && _loadedUserId == userId) return;

      final rows = await dbHelper.getHistoriqueCompletByUser(userId);

      final List<Prise> loaded = [];

      for (final row in rows) {
        final dt = DateTime.tryParse('${row['date_heure'] ?? ''}');

        if (dt == null) continue;

        final medNom = '${row['medicament_nom'] ?? 'Médicament'}';
        final dosage = '${row['dosage'] ?? ''}';

        final label = dosage.isEmpty ? medNom : '$medNom ($dosage)';

        final statut = _mapStatut('${row['statut'] ?? 'PRIS'}');

        loaded.add(
          Prise(date: dt.toLocal(), medicament: label, statut: statut),
        );
      }

      _prises
        ..clear()
        ..addAll(loaded);

      _loadedUserId = userId;
      _loaded = true;
      notifyListeners();
    } catch (_) {
      // Keep the screen usable if the history query is temporarily unavailable.
    }
  }

  bool estPrise(String medicament, DateTime date) {
    return _prises.any(
      (p) =>
          p.medicament == medicament &&
          p.date == date &&
          p.statut == PriseStatus.reussie,
    );
  }

  Future<void> ajouter(Prise prise, {int? traitementId}) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;
      final userId = await _resolveUserId(db);

      if (_loadedUserId != userId) {
        await load(force: true);
      }

      int? resolvedTraitId;

      // Si l'appelant fournit un traitement, vérifier qu'il appartient
      // réellement au compte actuellement connecté.
      if (traitementId != null) {
        final owned = await db.rawQuery(
          '''
          SELECT t.id
          FROM traitements t
          INNER JOIN medicaments m ON m.id = t.medicament_id
          WHERE t.id = ? AND m.user_id = ?
          LIMIT 1
          ''',
          [traitementId, userId],
        );
        if (owned.isNotEmpty) {
          resolvedTraitId = owned.first['id'] as int?;
        }
      } else {
        final meds = await dbHelper.getMedicamentsByUser(userId);

        for (final m in meds) {
          final nom = '${m['nom'] ?? ''}';
          if (nom.isEmpty || !prise.medicament.contains(nom)) continue;

          final medId = m['id'] as int?;
          if (medId == null) continue;

          final traitements = await dbHelper.getTraitementsByMedicament(medId);
          if (traitements.isNotEmpty && traitements.first['id'] != null) {
            resolvedTraitId = traitements.first['id'] as int;
            break;
          }
        }
      }

      // Sans traitement appartenant à ce compte, ne pas écrire de ligne.
      if (resolvedTraitId == null) return;

      await db.insert('prises_log', {
        'traitement_id': resolvedTraitId,
        'date_heure': prise.date.toIso8601String(),
        'date_prevue': prise.date.toIso8601String(),
        'statut': _toDbStatut(prise.statut),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      _prises.removeWhere(
        (p) => p.medicament == prise.medicament && p.date == prise.date,
      );
      _prises.add(prise);
      notifyListeners();

      if (prise.statut == PriseStatus.reussie) {
        NotificationInboxStore.instance.add(
          type: NotificationType.priseEffectuee,
          title: 'Prise effectuée',
          message: 'Vous avez pris ${prise.medicament}.',
        );
      }
    } catch (e) {
      debugPrint('Erreur enregistrement historique: $e');
    }
  }

  void supprimer(DateTime date, String medicament) {
    _prises.removeWhere((p) => p.medicament == medicament && p.date == date);

    notifyListeners();
  }
}