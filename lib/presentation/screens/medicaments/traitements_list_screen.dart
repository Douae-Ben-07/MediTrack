import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../data/database_helper.dart';

import '../../widgets/custom_button.dart';
import 'add_medicament_screen.dart' show MedicamentItem;
import '../../widgets/medicament_card.dart';
import '../history/history_screen.dart';
import '../../profil/profile_screen.dart';

/// UI model only.
class TreatmentGroupViewData {
  const TreatmentGroupViewData({
    required this.id,
    required this.name,
    required this.medications,
    this.nextDoseTime,
  });

  final String id;
  final String name;
  final String? nextDoseTime;
  final List<MedicamentItem> medications;
}

typedef TreatmentMedicationUpdateCallback = Future<bool> Function(
  TreatmentGroupViewData treatment,
  MedicamentItem medication,
  Map<String, String> updatedData,
);

class TreatmentsListScreen extends StatefulWidget {
  const TreatmentsListScreen({
    super.key,
    required this.treatments,
    this.onAddTreatment,
    this.onDeleteRequested,
    this.onDeleteMedicationRequested,
    this.onUpdateMedicationRequested,
  });

  final List<TreatmentGroupViewData> treatments;
  final VoidCallback? onAddTreatment;

  final Future<bool> Function(TreatmentGroupViewData treatment)?
  onDeleteRequested;

  final Future<bool> Function(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
  )?
  onDeleteMedicationRequested;

  final TreatmentMedicationUpdateCallback? onUpdateMedicationRequested;

  @override
  State<TreatmentsListScreen> createState() => _TreatmentsListScreenState();
}

class _TreatmentsListScreenState extends State<TreatmentsListScreen> {
  static const Color _primary = Color(0xFF176D58);
  static const Color _background = Color(0xFFE8F6F1);
  static const Color _field = Color(0xFFDDEFE8);
  static const Color _textSecondary = Color(0xFF687873);
  static const Color _danger = Color(0xFFE96F75);

  String _query = '';

  final Set<String> _removedLocally = <String>{};

  List<TreatmentGroupViewData> get _filteredTreatments {
    final query = _query.trim().toLowerCase();

    return widget.treatments.where((treatment) {
      if (_removedLocally.contains(treatment.id)) {
        return false;
      }

      return query.isEmpty || treatment.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _addTreatment() async {
    if (widget.onAddTreatment == null) {
      _showMessage('Reliez ce bouton au formulaire de création de traitement.');
      return;
    }

    widget.onAddTreatment!.call();
  }

  Future<bool> _deleteTreatment(TreatmentGroupViewData treatment) async {
    final delete = widget.onDeleteRequested;

    if (delete == null) {
      _showMessage(
        'La suppression doit être reliée à la fonction fournie par Data.',
      );
      return false;
    }

    try {
      final deleted = await delete(treatment);

      if (deleted && mounted) {
        setState(() {
          _removedLocally.add(treatment.id);
        });
      }

      return deleted;
    } catch (error) {
      if (mounted) {
        _showMessage('Erreur lors de la suppression : $error');
      }

      return false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openTreatment(TreatmentGroupViewData treatment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TreatmentMedicationsScreen(
          treatment: treatment,
          onDeleteMedicationRequested: widget.onDeleteMedicationRequested,
          onUpdateMedicationRequested: widget.onUpdateMedicationRequested,
        ),
      ),
    );
  }

  Widget _bottomNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          _navItem(Icons.home_outlined, 'home'.tr(), 0),
          _navItem(Icons.medication_outlined, 'treatments_title'.tr(), 1),
          _navItem(Icons.calendar_month_outlined, 'history'.tr(), 2),
          _navItem(Icons.person_outline, 'profile'.tr(), 3),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = index == 1;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (selected) return;

          Navigator.of(context).popUntil((route) => route.isFirst);

          if (index == 2) {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => HistoriqueScreen()));
          } else if (index == 3) {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => ProfileScreen()));
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? _primary : const Color(0xFF8C9691),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8,
                color: selected ? _primary : const Color(0xFF8C9691),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 22,
              height: 2,
              decoration: BoxDecoration(
                color: selected ? _primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        final treatments = _filteredTreatments;

        return Scaffold(
          backgroundColor: _background,
          bottomNavigationBar: _bottomNav(),
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                senior ? 24 : 20,
                senior ? 22 : 16,
                senior ? 24 : 20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Icon(
                          Icons.chevron_left,
                          color: _primary,
                          size: senior ? 38 : 27,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'treatments_title'.tr(),
                          style: TextStyle(
                            fontSize: senior ? 27 : 20,
                            fontWeight: FontWeight.w600,
                            color: _primary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _addTreatment,
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          width: senior ? 46 : 36,
                          height: senior ? 46 : 36,
                          decoration: const BoxDecoration(
                            color: _primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.add,
                            color: Colors.white,
                            size: senior ? 29 : 23,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 31, top: 2),
                    child: Text(
                      'manage_treatments_subtitle'.tr(),
                      style: TextStyle(
                        fontSize: senior ? 17 : 12,
                        color: _textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(height: senior ? 22 : 16),
                  TextField(
                    style: TextStyle(fontSize: senior ? 19 : 13),
                    onChanged: (value) {
                      setState(() => _query = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'search_treatment_hint'.tr(),
                      hintStyle: TextStyle(
                        fontSize: senior ? 17 : 12,
                        color: _textSecondary,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: senior ? 29 : 19,
                        color: _textSecondary,
                      ),
                      filled: true,
                      fillColor: _field,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: senior ? 17 : 9,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  SizedBox(height: senior ? 22 : 17),
                  Expanded(
                    child: treatments.isEmpty
                        ? _emptyState(senior)
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 18),
                            itemCount: treatments.length,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: senior ? 18 : 14),
                            itemBuilder: (context, index) =>
                                _treatmentCard(treatments[index], senior),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState(bool senior) {
    final noTreatments = widget.treatments.isEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: senior ? 82 : 62,
            color: _primary.withValues(alpha: 0.45),
          ),
          SizedBox(height: senior ? 18 : 12),
          Text(
            noTreatments
                ? 'no_treatments_added'.tr()
                : 'no_treatments_found'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: senior ? 20 : 14, color: _textSecondary),
          ),
          if (noTreatments) ...[
            const SizedBox(height: 8),
            Text(
              'press_plus_to_add_treatment'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: senior ? 17 : 12,
                color: _textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _treatmentCard(TreatmentGroupViewData treatment, bool senior) {
    return Dismissible(
      key: ValueKey('treatment_${treatment.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _deleteTreatment(treatment),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: _danger,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.delete_outline,
              color: Colors.white,
              size: senior ? 25 : 20,
            ),
            const SizedBox(height: 3),
            Text(
              'delete_treatment'.tr(),
              style: TextStyle(
                color: Colors.white,
                fontSize: senior ? 12 : 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () => _openTreatment(treatment),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: senior ? 18 : 13,
              vertical: senior ? 19 : 12,
            ),
            child: Row(
              children: [
                Container(
                  width: senior ? 58 : 42,
                  height: senior ? 58 : 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F3EE),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.medication_outlined,
                    color: _primary,
                    size: senior ? 32 : 25,
                  ),
                ),
                SizedBox(width: senior ? 16 : 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        treatment.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: senior ? 19 : 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF202927),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        treatment.nextDoseTime == null ||
                                treatment.nextDoseTime!.isEmpty
                            ? 'next_dose_not_defined'.tr()
                            : 'next_dose_time'.tr(
                                args: [treatment.nextDoseTime!],
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: senior ? 16 : 10,
                          color: const Color(0xFF303A36),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Icon(
                  Icons.chevron_right,
                  color: _primary,
                  size: senior ? 31 : 25,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Second level: medicines belonging to the selected treatment.
class TreatmentMedicationsScreen extends StatefulWidget {
  const TreatmentMedicationsScreen({
    super.key,
    required this.treatment,
    this.onDeleteMedicationRequested,
    this.onUpdateMedicationRequested,
  });

  final TreatmentGroupViewData treatment;

  final Future<bool> Function(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
  )?
  onDeleteMedicationRequested;

  final TreatmentMedicationUpdateCallback? onUpdateMedicationRequested;

  @override
  State<TreatmentMedicationsScreen> createState() =>
      _TreatmentMedicationsScreenState();
}

class _TreatmentMedicationsScreenState
    extends State<TreatmentMedicationsScreen> {
  static const Color _primary = Color(0xFF176D58);
  static const Color _background = Color(0xFFE8F6F1);
  static const Color _field = Color(0xFFDDEFE8);
  static const Color _textSecondary = Color(0xFF687873);
  static const Color _danger = Color(0xFFE96F75);

  String _query = '';

  final Set<String> _removedLocally = <String>{};

  String _medicationKey(MedicamentItem item) {
    return item.id?.toString() ?? '${item.nom}_${item.prochainePrise ?? ''}';
  }

  List<MedicamentItem> get _filteredMedications {
    final query = _query.trim().toLowerCase();

    return widget.treatment.medications.where((item) {
      if (_removedLocally.contains(_medicationKey(item))) {
        return false;
      }

      return query.isEmpty ||
          item.nom.toLowerCase().contains(query) ||
          item.dosage.toLowerCase().contains(query);
    }).toList();
  }

  Future<bool> _deleteMedication(MedicamentItem item) async {
    try {
      // Si le parent fournit une fonction, on l'utilise.
      final delete = widget.onDeleteMedicationRequested;

      if (delete != null) {
        return await delete(widget.treatment, item);
      }

      // Sinon, suppression directe dans SQLite.
      final int? medicationId = item.id;

      if (medicationId == null) {
        _showMessage('Impossible de supprimer : ID du médicament absent.');
        return false;
      }

      final deleted = await DatabaseHelper.instance.deleteMedicament(
        medicationId,
      );

      return deleted > 0;
    } catch (error) {
      if (mounted) {
        _showMessage('Erreur lors de la suppression : $error');
      }
      return false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ==========================================================
  // SAVE MEDICATION
  // ==========================================================

  Future<bool> _saveMedication(
    MedicamentItem item,
    Map<String, String> updatedData,
  ) async {
    try {
      // 1. Si le parent fournit déjà une fonction de mise à jour,
      // on l'utilise en priorité.
      final callback = widget.onUpdateMedicationRequested;

      if (callback != null) {
        return await callback(widget.treatment, item, updatedData);
      }

      // 2. Sinon, on sauvegarde directement dans SQLite.
      final int? medicationId = item.id;

      if (medicationId == null) {
        if (mounted) {
          _showMessage('Impossible de modifier ce médicament : ID absent.');
        }
        return false;
      }

      final bool saved = await DatabaseHelper.instance.updateMedicamentComplet(
        medicamentId: medicationId,
        data: updatedData,
      );

      if (saved && mounted) {
        _showMessage('Modifications enregistrées.');
      } else if (mounted) {
        _showMessage('Échec de la sauvegarde.');
      }

      return saved;
    } catch (error) {
      if (mounted) {
        _showMessage('Erreur lors de la sauvegarde : $error');
      }

      return false;
    }
  }

  // ==========================================================
  // OPEN MEDICATION DETAILS
  // ==========================================================

  void _openMedication(MedicamentItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicamentDetailScreen(
          nom: item.nom,
          dosage: item.dosage,
          forme: item.forme,
          stock: item.stock,
          seuil: item.seuil,
          frequence: item.frequence,
          heuresPrise: item.heuresPrise,
          dateDebut: item.dateDebut,
          dateFin: item.dateFin,
          contact: item.contact,

          // Important: the save callback is no longer null.
          onSave: (updatedData) {
            return _saveMedication(item, updatedData);
          },
        ),
      ),
    );
  }

  Widget _bottomNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          _navItem(Icons.home_outlined, 'home'.tr(), 0),
          _navItem(Icons.medication_outlined, 'treatments_title'.tr(), 1),
          _navItem(Icons.calendar_month_outlined, 'history'.tr(), 2),
          _navItem(Icons.person_outline, 'profile'.tr(), 3),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = index == 1;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (selected) return;

          Navigator.of(context).popUntil((route) => route.isFirst);

          if (index == 2) {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => HistoriqueScreen()));
          } else if (index == 3) {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => ProfileScreen()));
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? _primary : const Color(0xFF8C9691),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8,
                color: selected ? _primary : const Color(0xFF8C9691),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 22,
              height: 2,
              decoration: BoxDecoration(
                color: selected ? _primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        final medications = _filteredMedications;

        return Scaffold(
          backgroundColor: _background,
          bottomNavigationBar: _bottomNav(),
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                senior ? 24 : 20,
                senior ? 18 : 12,
                senior ? 24 : 20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Icon(
                          Icons.chevron_left,
                          color: _primary,
                          size: senior ? 38 : 27,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.treatment.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _primary,
                            fontSize: senior ? 25 : 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 31, top: 1),
                    child: Text(
                      'manage_treatments_subtitle'.tr(),
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: senior ? 16 : 10,
                      ),
                    ),
                  ),
                  SizedBox(height: senior ? 20 : 14),
                  TextField(
                    style: TextStyle(fontSize: senior ? 18 : 12),
                    onChanged: (value) {
                      setState(() => _query = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'search_medicine_hint'.tr(),
                      hintStyle: TextStyle(
                        color: _textSecondary,
                        fontSize: senior ? 16 : 10,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: _textSecondary,
                        size: senior ? 28 : 18,
                      ),
                      filled: true,
                      fillColor: _field,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: senior ? 16 : 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  SizedBox(height: senior ? 20 : 14),
                  Expanded(
                    child: medications.isEmpty
                        ? Center(
                            child: Text(
                              widget.treatment.medications.isEmpty
                                  ? 'no_medicine_added'.tr()
                                  : 'no_medicine_found'.tr(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _textSecondary,
                                fontSize: senior ? 19 : 13,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 18),
                            itemCount: medications.length,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: senior ? 16 : 10),
                            itemBuilder: (context, index) =>
                                _medicationCard(medications[index], senior),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _medicationCard(MedicamentItem item, bool senior) {
    final nextDose =
        item.prochainePrise ??
        (item.heuresPrise.isNotEmpty ? item.heuresPrise.first : null);

    return Dismissible(
      key: ValueKey('medication_${_medicationKey(item)}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _deleteMedication(item),
      onDismissed: (_) {
        final medicationKey = _medicationKey(item);

        setState(() {
          // Retirer le médicament de la liste réellement affichée,
          // pas seulement le masquer temporairement.
          widget.treatment.medications.removeWhere(
            (medication) => _medicationKey(medication) == medicationKey,
          );
          _removedLocally.add(medicationKey);
        });
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 17),
        decoration: BoxDecoration(
          color: _danger,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.delete_outline,
              color: Colors.white,
              size: senior ? 24 : 19,
            ),
            const SizedBox(height: 2),
            Text(
              'delete_treatment'.tr(),
              style: TextStyle(
                color: Colors.white,
                fontSize: senior ? 12 : 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openMedication(item),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: senior ? 16 : 11,
              vertical: senior ? 17 : 10,
            ),
            child: Row(
              children: [
                Container(
                  width: senior ? 54 : 38,
                  height: senior ? 54 : 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F3EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _medicationIcon(item.forme),
                    color: _primary,
                    size: senior ? 31 : 23,
                  ),
                ),
                SizedBox(width: senior ? 13 : 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFF202927),
                          fontSize: senior ? 18 : 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${item.dosage} ${item.forme}'.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: senior ? 14 : 9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nextDose == null || nextDose.isEmpty
                            ? 'next_dose_not_defined'.tr()
                            : 'next_dose_time'.tr(args: [nextDose]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFF303A36),
                          fontSize: senior ? 14 : 9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: senior ? 10 : 7,
                    vertical: senior ? 7 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4EE),
                    border: Border.all(color: const Color(0xFFB7DDCC)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'stock_value'.tr(args: [item.stock.toString()]),
                    style: TextStyle(
                      color: _primary,
                      fontSize: senior ? 13 : 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: _primary,
                  size: senior ? 29 : 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _medicationIcon(String form) {
    switch (form.toLowerCase()) {
      case 'sirop':
        return Icons.local_drink;
      case 'inhalateur':
        return Icons.air;
      case 'injection':
        return Icons.vaccines;
      case 'gélule':
      case 'gelule':
        return Icons.medication;
      default:
        return Icons.medication_outlined;
    }
  }
}
