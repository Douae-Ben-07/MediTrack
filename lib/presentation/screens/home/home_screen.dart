import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../data/database_helper.dart';

import 'package:meditrack/services/dose_watcher.dart';
import 'package:meditrack/presentation/notification/notification_screen.dart'
    show NotificationInboxStore, NotificationsScreen;

import '../medicaments/add_medicament_screen.dart';
import '../medicaments/traitements_list_screen.dart';

import '../../widgets/custom_button.dart';
import '../history/history_screen.dart';
import '../medicaments/planing_screen.dart';
import '../medicaments/statistiques.dart';
import '../../PDF/rapport_pdf_screen.dart';
//import '../../scanner/scanner_screen.dart';
import '../../profil/profile_screen.dart';

import 'package:meditrack/services/scanner_camera_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.userName = 'Utilisateur',
    this.onPlanning,
    this.onQrCode,
    this.onStatistiques,
    this.onRapportPdf,
    this.onHistorique,
    this.onProfil,
    this.onNotifications,
    this.onSeniorChanged,
    this.treatments = const [],
    this.onAddTreatment,
    this.onDeleteTreatmentRequested,
    this.onDeleteMedicationRequested,
    this.onUpdateMedicationRequested,
  });

  final String userName;

  final VoidCallback? onPlanning;
  final VoidCallback? onQrCode;
  final VoidCallback? onStatistiques;
  final VoidCallback? onRapportPdf;
  final VoidCallback? onHistorique;
  final VoidCallback? onProfil;
  final VoidCallback? onNotifications;
  final ValueChanged<bool>? onSeniorChanged;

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

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color green = Color(0xFF16856B);
  static const Color darkGreen = Color(0xFF12634F);
  static const Color background = Color(0xFFF1F8F5);
  static const Color textColor = Color(0xFF263C36);
  static const Color grey = Color(0xFF8C8F8E);

  bool seniorMode = false;

  @override
  void initState() {
    super.initState();
    MedicamentStore.instance.load();
    PriseStore.instance.load();
    DoseWatcher.start();
  }

  @override
  void dispose() {
    DoseWatcher.stop();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _ouvrirAjouterMedicament() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicamentScreen()),
    );

    if (!mounted) return;

    if (result != null) {
      await MedicamentStore.instance.load(force: true);
    }
  }

  Future<void> _ajouterMedicamentDepuisTraitements() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicamentScreen()),
    );

    if (!mounted || result == null) return;

    await MedicamentStore.instance.load(force: true);

    if (!mounted) return;

    Navigator.of(context).pop();

    await _ouvrirTraitements();
  }

  // Regrouper les médicaments selon le nom du traitement.
  List<TreatmentGroupViewData> _buildTreatmentGroups(
    List<MedicamentItem> medications,
  ) {
    final Map<String, List<MedicamentItem>> grouped = {};
    final Map<String, String> displayNames = {};

    for (final medication in medications) {
      final treatmentName = medication.nomTraitement.trim();

      // Ignorer les médicaments sans traitement.
      if (treatmentName.isEmpty) continue;

      // Regroupement sans tenir compte des majuscules/minuscules.
      final key = treatmentName.toLowerCase();

      displayNames.putIfAbsent(key, () => treatmentName);
      grouped.putIfAbsent(key, () => <MedicamentItem>[]);

      grouped[key]!.add(medication);
    }

    return grouped.entries.map((entry) {
      final groupMedications = entry.value;

      String? nextDose;

      for (final medication in groupMedications) {
        if (medication.prochainePrise != null &&
            medication.prochainePrise.toString().isNotEmpty) {
          nextDose = medication.prochainePrise.toString();
          break;
        }

        if (medication.heuresPrise.isNotEmpty) {
          nextDose = medication.heuresPrise.first;
          break;
        }
      }

      return TreatmentGroupViewData(
        id: 'treatment_${entry.key}',
        name: displayNames[entry.key]!,
        medications: List<MedicamentItem>.unmodifiable(groupMedications),
        nextDoseTime: nextDose,
      );
    }).toList();
  }

  // Supprimer un traitement complet : dans cette application, un traitement
  // affiché dans la liste est un groupe de médicaments partageant le même nom.
  // On supprime donc chaque médicament du groupe dans une seule transaction.
  Future<bool> _supprimerTraitement(TreatmentGroupViewData treatment) async {
    try {
      // Garder la possibilité d'utiliser une fonction Data fournie par l'écran parent.
      if (widget.onDeleteTreatmentRequested != null) {
        final deleted = await widget.onDeleteTreatmentRequested!(treatment);
        if (deleted) await MedicamentStore.instance.load(force: true);
        return deleted;
      }

      final ids = treatment.medications
          .map((medication) => medication.id)
          .whereType<int>()
          .toSet()
          .toList();

      if (ids.isEmpty || ids.length != treatment.medications.length) {
        throw StateError('Identifiant médicament manquant pour ce traitement.');
      }

      final db = await DatabaseHelper.instance.database;
      await db.transaction((txn) async {
        for (final id in ids) {
          final count = await txn.delete(
            'medicaments',
            where: 'id = ?',
            whereArgs: [id],
          );
          if (count != 1) {
            throw StateError('Impossible de supprimer le médicament $id.');
          }
        }
      });

      await MedicamentStore.instance.load(force: true);
      return true;
    } catch (error) {
      debugPrint('Erreur suppression traitement: $error');
      return false;
    }
  }

  // Supprimer un seul médicament depuis le détail d'un traitement.
  Future<bool> _supprimerMedicament(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
  ) async {
    try {
      if (widget.onDeleteMedicationRequested != null) {
        final deleted = await widget.onDeleteMedicationRequested!(
          treatment,
          medication,
        );
        if (deleted) await MedicamentStore.instance.load(force: true);
        return deleted;
      }

      final id = medication.id;
      if (id == null) {
        throw StateError('Identifiant du médicament introuvable.');
      }

      final count = await DatabaseHelper.instance.deleteMedicament(id);
      if (count != 1) return false;

      await MedicamentStore.instance.load(force: true);
      return true;
    } catch (error) {
      debugPrint('Erreur suppression médicament: $error');
      return false;
    }
  }

  Future<bool> _modifierMedicament(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
    Map<String, String> updatedData,
  ) async {
    final id = medication.id;
    if (id == null) return false;

    try {
      final saved = await DatabaseHelper.instance.updateMedicamentComplet(
        medicamentId: id,
        data: updatedData,
      );

      if (saved) {
        await MedicamentStore.instance.load(force: true);
      }

      return saved;
    } catch (e) {
      debugPrint('Erreur modification médicament: $e');
      rethrow;
    }
  }

  Future<void> _ouvrirTraitements() async {
    await MedicamentStore.instance.load(force: true);

    if (!mounted) return;

    final treatments = _buildTreatmentGroups(MedicamentStore.instance.items);

    final TreatmentMedicationUpdateCallback updateCallback =
        widget.onUpdateMedicationRequested ?? _modifierMedicament;

    _push(
      TreatmentsListScreen(
        treatments: treatments,

        onAddTreatment: _ajouterMedicamentDepuisTraitements,

        onDeleteRequested: _supprimerTraitement,

        onDeleteMedicationRequested: _supprimerMedicament,

        onUpdateMedicationRequested: updateCallback,
      ),
    );
  }

  void _ouvrirPlanning() {
    _push(const PlanningScreen());
  }

  void _ouvrirStatistiques() {
    _push(const StatistiquesScreen());
  }

  void _ouvrirNotifications() {
    if (widget.onNotifications != null) {
      widget.onNotifications!();
      return;
    }

    _push(const NotificationsScreen());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, modeSenior, _) {
        final media = MediaQuery.of(context);

        return MediaQuery(
          data: media.copyWith(
            textScaler: modeSenior
                ? TextScaler.linear(media.textScaler.scale(1.2))
                : media.textScaler,
          ),
          child: Scaffold(
            backgroundColor: background,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    const SizedBox(height: 8),
                    Text(
                      'home_greeting'.tr(args: [widget.userName]),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: green,
                      ),
                    ),
                    Text(
                      'home_health_message'.tr(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: grey,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _prochainePriseCard(),
                    const SizedBox(height: 10),
                    _ajouterButton(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.dashboard, color: green, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          'home_features'.tr(),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.medication_outlined,
                            'treatments_title'.tr(),
                            'home_view_treatments'.tr(),
                            onTap: _ouvrirTraitements,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _featureCard(
                            Icons.calendar_month,
                            'home_planning'.tr(),
                            'home_dose_schedule'.tr(),
                            onTap: _ouvrirPlanning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.qr_code_scanner,
                            'home_qr_code'.tr(),
                            'home_scan_medicine'.tr(),
                            //onTap: () => _push(const ScannerCameraPage()),
                            onTap: () async {
                              final navigator = Navigator.of(context);
                              final rawResult = await navigator.push(
                                MaterialPageRoute(
                                  builder: (_) => const ScannerCameraPage(),
                                ),
                              );

                              if (!mounted || rawResult is! Map) return;

                              await navigator.push(
                                MaterialPageRoute(
                                  builder: (_) => AddMedicamentScreen(
                                    initialNom: rawResult['nom']?.toString(),
                                    initialDosage: rawResult['dosage']
                                        ?.toString(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _featureCard(
                            Icons.bar_chart,
                            'home_statistics'.tr(),
                            'home_dose_tracking'.tr(),
                            onTap: _ouvrirStatistiques,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.picture_as_pdf,
                            'home_pdf_report'.tr(),
                            'home_generate_report'.tr(),
                            iconColor: Colors.red,
                            onTap: () {
                              _push(const RapportPdfScreen());
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: _seniorCard()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _rapportSuivi(),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: _bottomNav(modeSenior: modeSenior),
          ),
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        Image.asset(
          'assets/images/logins.png',
          width: 56,
          height: 56,
          errorBuilder: (_, _, _) => Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: green,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.medication, color: Colors.white, size: 22),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'MediTrack',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: green,
          ),
        ),
        const Spacer(),
        ListenableBuilder(
          listenable: NotificationInboxStore.instance,
          builder: (context, _) {
            final unreadCount = NotificationInboxStore.instance.items
                .where((item) => item.isNew)
                .length;

            return IconButton(
              tooltip: 'notifications'.tr(),
              onPressed: _ouvrirNotifications,
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text('$unreadCount'),
                child: const Icon(
                  Icons.notifications_none,
                  color: textColor,
                  size: 30,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _prochainePriseCard() {
    return AnimatedBuilder(
      animation: MedicamentStore.instance,
      builder: (context, _) {
        final items = MedicamentStore.instance.items;
        final MedicamentItem? first = items.isEmpty ? null : items.first;

        final String nom = first == null
            ? 'home_no_medicine'.tr()
            : (first.dosage.isEmpty
                  ? first.nom
                  : '${first.nom} ${first.dosage}');

        final String detail = first == null
            ? 'home_add_first_treatment'.tr()
            : (first.prochainePrise == null
                  ? 'home_no_scheduled_dose'.tr()
                  : 'home_today_dose'.tr(
                      args: [first.prochainePrise.toString()],
                    ));

        final bool aPrendre = first?.prochainePrise != null;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.medication_outlined, color: green, size: 27),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'home_next_dose'.tr(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    Text(
                      nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      detail,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              if (aPrendre)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDF3EA),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'home_to_take'.tr(),
                    style: const TextStyle(color: green, fontSize: 10),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _ajouterButton() {
    return Material(
      color: darkGreen,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: _ouvrirAjouterMedicament,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.white,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'home_add_medicine'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'home_add_new_treatment'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.add_circle_outline,
                size: 24,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rapportSuivi() {
    return ListenableBuilder(
      listenable: PriseStore.instance,
      builder: (context, _) {
        final store = PriseStore.instance;
        final int taux = store.tauxObservance.clamp(0, 100);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'home_tracking_report'.tr(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE5F5EF),
                      border: Border.all(
                        color: const Color(0xFFBCE6D5),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.favorite_border,
                      color: green,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$taux %',
                          style: const TextStyle(
                            color: green,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'home_effective_dose_rate'.tr(),
                          style: const TextStyle(
                            fontSize: 10,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: taux / 100,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFEAF0ED),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              green,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'home_doses_count'.tr(
                            args: [
                              store.nbReussies.toString(),
                              store.nbTotal.toString(),
                            ],
                          ),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bottomNav({required bool modeSenior}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      height: modeSenior ? 48 : 38,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _navItem(
            icon: Icons.home_outlined,
            label: 'home'.tr(),
            index: 0,
            currentIndex: 0,
          ),
          _navItem(
            icon: Icons.medication_outlined,
            label: 'treatments_title'.tr(),
            index: 1,
            currentIndex: 0,
          ),
          _navItem(
            icon: Icons.calendar_month_outlined,
            label: 'history'.tr(),
            index: 2,
            currentIndex: 0,
          ),
          _navItem(
            icon: Icons.person_outline,
            label: 'profile'.tr(),
            index: 3,
            currentIndex: 0,
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required int index,
    required int currentIndex,
  }) {
    final selected = index == currentIndex;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (selected) return;

          Navigator.of(context).popUntil((route) => route.isFirst);

          switch (index) {
            case 1:
              _ouvrirTraitements();
              break;
            case 2:
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => HistoriqueScreen()));
              break;
            case 3:
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
              break;
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected
                  ? const Color(0xFF1F7A52)
                  : const Color(0xFF8C9691),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7.5,
                color: selected
                    ? const Color(0xFF1F7A52)
                    : const Color(0xFF8C9691),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 20,
              height: 2,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF1F7A52) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureCard(
    IconData icon,
    String title,
    String subtitle, {
    Color iconColor = green,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 86),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E5A8A),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: darkGreen, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _seniorCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: green.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.accessibility_new, color: green, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'senior_mode'.tr(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.75,
            child: Switch(
              value: seniorMode,
              activeTrackColor: Colors.green,
              onChanged: (value) {
                setState(() {
                  seniorMode = value;
                });

                SeniorModeController.activer(value);
                widget.onSeniorChanged?.call(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}
