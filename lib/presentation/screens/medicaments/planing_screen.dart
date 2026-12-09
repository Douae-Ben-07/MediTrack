import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../history/history_screen.dart';
import 'add_medicament_screen.dart';

// ───────────────────────── Couleurs ─────────────────────────
const _kBg = Color(0xFFEAF5EF);
const _kGreen = Color(0xFF0F7B4F);
const _kGrey = Color(0xFF6B7280);
const _kEmpty = Color(0xFFDDE3E0);

// ───────────────────────── Écran : Mon planning ─────────────────────────
class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  static const _jours = [
    'planning_mon',
    'planning_tue',
    'planning_wed',
    'planning_thu',
    'planning_fri',
    'planning_sat',
    'planning_sun',
  ];

  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _selected = DateTime(n.year, n.month, n.day);
  }

  // ---------- Outils ----------
  DateTime? _parse(String? s) {
    if (s == null || s.isEmpty) return null;
    final p = s.split('/');
    if (p.length != 3) return null;
    final j = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final a = int.tryParse(p[2]);
    if (j == null || m == null || a == null) return null;
    return DateTime(a, m, j);
  }

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Date + heure exacte d'une prise, pour le jour sélectionné
  DateTime _datePrise(String heure) {
    final parts = heure.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final min = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(_selected.year, _selected.month, _selected.day, h, min);
  }

  /// La prise est-elle déjà cochée ? (lu depuis PriseStore)
  bool _estPrise(MedicamentItem m, String heure) {
    return PriseStore.instance.estPrise(m.nom, _datePrise(heure));
  }

  void _basculerPrise(MedicamentItem m, String heure) {
    final date = _datePrise(heure);
    if (PriseStore.instance.estPrise(m.nom, date)) {
      PriseStore.instance.supprimer(date, m.nom);
    } else {
      PriseStore.instance.ajouter(
        Prise(date: date, medicament: m.nom, statut: PriseStatus.reussie),
      );
    }
    // Pas de setState : ListenableBuilder se met à jour via PriseStore
  }

  /// Les 7 jours de la semaine (Lundi → Dimanche)
  List<DateTime> get _semaine {
    final n = DateTime.now();
    final lundi = DateTime(
      n.year,
      n.month,
      n.day,
    ).subtract(Duration(days: n.weekday - 1));
    return List.generate(7, (i) => lundi.add(Duration(days: i)));
  }

  /// Est-ce que le traitement est actif le jour choisi ?
  bool _actifCeJour(MedicamentItem m) {
    final debut = _parse(m.dateDebut);
    final fin = _parse(m.dateFin);
    if (debut != null && _selected.isBefore(debut)) return false;
    if (fin != null && _selected.isAfter(fin)) return false;
    return true;
  }

  List<String> _heures(MedicamentItem m) {
    final h = m.heuresPrise.isNotEmpty
        ? [...m.heuresPrise]
        : (m.prochainePrise != null ? [m.prochainePrise!] : <String>[]);
    h.sort();
    return h;
  }

  String _formeTraduite(String forme) {
    switch (forme.trim().toLowerCase()) {
      case 'comprimé':
      case 'comprime':
      case 'comprimés':
      case 'comprimes':
      case 'tablet':
      case 'tablette':
        return 'form_tablet'.tr();

      case 'gélule':
      case 'gelule':
      case 'gélules':
      case 'gelules':
      case 'capsule':
        return 'form_capsule'.tr();

      case 'sirop':
      case 'syrup':
        return 'form_syrup'.tr();

      case 'injection':
      case 'injectable':
        return 'form_injection'.tr();

      case 'inhalateur':
      case 'inhaler':
        return 'form_inhaler'.tr();

      case 'autre':
      case 'other':
        return 'form_other'.tr();

      default:
        return forme.isEmpty ? 'planning_dose'.tr() : forme;
    }
  }

  Future<void> _ajouter() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicamentScreen()),
    );
    if (mounted) setState(() {});
  }

  // ---------- Build ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListenableBuilder(
          // Écoute les médicaments ET les prises
          listenable: Listenable.merge([
            MedicamentStore.instance,
            PriseStore.instance,
          ]),
          builder: (context, _) {
            final meds = MedicamentStore.instance.items
                .where(_actifCeJour)
                .toList();

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_left,
                            color: _kGreen,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'planning_title'.tr(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: _kGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Semaine
                  _semaineCard(),
                  const SizedBox(height: 18),

                  // Traitements du jour
                  Expanded(
                    child: meds.isEmpty
                        ? Center(
                            child: Text(
                              'planning_no_treatment'.tr(),
                              style: const TextStyle(
                                color: _kGrey,
                                fontSize: 15,
                              ),
                            ),
                          )
                        : ListView(
                            children: [
                              for (final m in meds) _traitementBloc(m),
                            ],
                          ),
                  ),

                  const SizedBox(height: 12),

                  // Bouton
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _ajouter,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        'planning_add_reminder'.tr(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------- Carte de la semaine ----------
  Widget _semaineCard() {
    final jours = _semaine;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (int i = 0; i < 7; i++) _jourItem(_jours[i].tr(), jours[i]),
        ],
      ),
    );
  }

  Widget _jourItem(String label, DateTime date) {
    final actif = _dayKey(date) == _dayKey(_selected);
    return GestureDetector(
      onTap: () => setState(() => _selected = date),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: actif ? _kGreen : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: actif ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Bloc d'un traitement ----------
  Widget _traitementBloc(MedicamentItem m) {
    final heures = _heures(m);

    // La première prise non cochée = la prochaine (cloche)
    final prochaine = heures.indexWhere((h) => !_estPrise(m, h));

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${'planning_treatment'.tr()} : ${m.nom}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (int i = 0; i < heures.length; i++) ...[
                  _priseRow(m, heures[i], i == prochaine),
                  if (i != heures.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.black87,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priseRow(MedicamentItem m, String heure, bool estProchaine) {
    final prise = _estPrise(m, heure);
    final forme = _formeTraduite(m.forme);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.access_time, color: _kGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heure,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '1 $forme',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kGrey,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _basculerPrise(m, heure),
            child: _statutIcon(prise, estProchaine),
          ),
        ],
      ),
    );
  }

  Widget _statutIcon(bool prise, bool estProchaine) {
    if (prise) {
      return Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
        child: const Icon(Icons.check, color: Colors.white, size: 20),
      );
    }

    if (estProchaine) {
      return const SizedBox(
        width: 32,
        height: 32,
        child: Icon(Icons.notifications_none, color: _kGreen, size: 30),
      );
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _kEmpty,
        shape: BoxShape.circle,
        border: Border.all(color: _kGreen, width: 3),
      ),
    );
  }
}
