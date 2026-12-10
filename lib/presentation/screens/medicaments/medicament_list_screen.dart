import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import 'add_medicament_screen.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/medicament_card.dart';
import '../history/history_screen.dart';
import '../../profil/profile_screen.dart';

// ===============================
// PAGE MEDICAMENTS
// ===============================

class MedicamentListScreen extends StatefulWidget {
  const MedicamentListScreen({super.key, this.onItemPressed});

  final void Function(MedicamentItem item)? onItemPressed;

  @override
  State<MedicamentListScreen> createState() => _MedicamentListScreenState();
}

class _MedicamentListScreenState extends State<MedicamentListScreen> {
  static const Color _primary = Color(0xFF0B7A4B);
  static const Color _background = Color(0xFFE8F5EE);
  static const Color _field = Color(0xFFDDE5E0);
  static const Color _textSecondary = Color(0xFF6B7280);

  static const Color _successSoft = Color(0xFFD5EDDF);
  static const Color _danger = Color(0xFFB71C1C);
  static const Color _dangerSoft = Color(0xFFF7A8A8);

  String _query = '';

  // ===============================
  // RECHERCHE
  // ===============================

  List<MedicamentItem> _filtrer(List<MedicamentItem> tous) {
    if (_query.isEmpty) return tous;

    return tous.where((m) => m.nom.toLowerCase().contains(_query)).toList();
  }

  // ===============================
  // AJOUTER UN MEDICAMENT
  // ===============================

  Future<void> _ajouterMedicament() async {
    final data = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicamentScreen()),
    );

    if (!mounted || data == null) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('medicine_added_successfully'.tr())));
  }

  // ===============================
  // OUVRIR LES DETAILS
  // ===============================

  void _ouvrirDetails(MedicamentItem m) {
    widget.onItemPressed?.call(m);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicamentDetailScreen(
          nom: m.nom,
          dosage: m.dosage,
          forme: m.forme,
          stock: m.stock,
          seuil: m.seuil,
          frequence: m.frequence,
          heuresPrise: m.heuresPrise,
          dateDebut: m.dateDebut,
          dateFin: m.dateFin,
          contact: m.contact,
        ),
      ),
    );
  }

  // ===============================
  // BARRE DE NAVIGATION
  // ===============================

  Widget _bottomNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      height: 38,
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
            currentIndex: 1,
          ),
          _navItem(
            icon: Icons.medication_outlined,
            label: 'medication'.tr(),
            index: 1,
            currentIndex: 1,
          ),
          _navItem(
            icon: Icons.calendar_month_outlined,
            label: 'history'.tr(),
            index: 2,
            currentIndex: 1,
          ),
          _navItem(
            icon: Icons.person_outline,
            label: 'profile'.tr(),
            index: 3,
            currentIndex: 1,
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
            case 0:
              break;
            case 2:
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => HistoriqueScreen()));
              break;
            case 3:
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => ProfileScreen()));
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        return Scaffold(
          backgroundColor: _background,

          // BOUTON AJOUTER
          floatingActionButton: SizedBox(
            width: senior ? 68 : 56,
            height: senior ? 68 : 56,
            child: FloatingActionButton(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              tooltip: 'add_medicine_title'.tr(),
              onPressed: _ajouterMedicament,
              child: Icon(Icons.add, size: senior ? 34 : 24),
            ),
          ),

          // BARRE DE NAVIGATION
          bottomNavigationBar: _bottomNav(),

          // BODY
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
                  // EN-TETE
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Icon(
                          Icons.chevron_left,
                          color: _primary,
                          size: senior ? 38 : 26,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'medicaments_title'.tr(),
                        style: TextStyle(
                          fontSize: senior ? 27 : 20,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                    ],
                  ),

                  Padding(
                    padding: const EdgeInsets.only(left: 28, top: 2),
                    child: Text(
                      'manage_treatments_subtitle'.tr(),
                      style: TextStyle(
                        fontSize: senior ? 17 : 12,
                        color: _textSecondary,
                      ),
                    ),
                  ),

                  SizedBox(height: senior ? 22 : 16),

                  // RECHERCHE
                  TextField(
                    style: TextStyle(fontSize: senior ? 19 : 14),
                    onChanged: (v) {
                      setState(() {
                        _query = v.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'search_medicine_hint'.tr(),
                      hintStyle: TextStyle(
                        fontSize: senior ? 17 : 13,
                        color: _textSecondary,
                      ),
                      prefixIcon: Icon(Icons.search, size: senior ? 30 : 20),
                      filled: true,
                      fillColor: _field,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: senior ? 18 : 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  SizedBox(height: senior ? 22 : 16),

                  // LISTE DES MEDICAMENTS
                  Expanded(
                    child: ListenableBuilder(
                      listenable: MedicamentStore.instance,
                      builder: (context, _) {
                        final tous = MedicamentStore.instance.actifs;
                        final items = _filtrer(tous);

                        if (items.isEmpty) {
                          return _vide(tous.isEmpty, senior);
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 90),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: senior ? 20 : 14),
                          itemBuilder: (_, i) => _card(items[i], senior),
                        );
                      },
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

  // ===============================
  // PAGE VIDE
  // ===============================

  Widget _vide(bool aucunMedicament, bool senior) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_outlined,
            size: senior ? 85 : 65,
            color: const Color(0x730B7A4B),
          ),

          SizedBox(height: senior ? 18 : 12),

          Text(
            aucunMedicament
                ? 'no_medicine_added'.tr()
                : 'no_medicine_found'.tr(),
            style: TextStyle(fontSize: senior ? 20 : 14, color: _textSecondary),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          if (aucunMedicament)
            Text(
              'press_plus_to_add_medicine'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: senior ? 17 : 12,
                color: _textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  // ===============================
  // CARTE MEDICAMENT
  // ===============================

  Widget _card(MedicamentItem m, bool senior) {
    final bool faible = m.stockFaible;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _ouvrirDetails(m),
        child: Padding(
          padding: EdgeInsets.all(senior ? 20 : 14),
          child: Row(
            children: [
              // ICONE
              Container(
                width: senior ? 60 : 44,
                height: senior ? 60 : 44,
                decoration: BoxDecoration(
                  color: _successSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForme(m.forme),
                  color: _primary,
                  size: senior ? 32 : 24,
                ),
              ),

              SizedBox(width: senior ? 16 : 12),

              // INFORMATIONS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: senior ? 20 : 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Text(
                      m.dosage,
                      style: TextStyle(
                        fontSize: senior ? 16 : 11,
                        color: _textSecondary,
                      ),
                    ),

                    SizedBox(height: senior ? 12 : 8),

                    Text(
                      m.prochainePrise == null
                          ? 'next_dose_not_defined'.tr()
                          : 'next_dose_time'.tr(args: [m.prochainePrise!]),
                      style: TextStyle(fontSize: senior ? 16 : 12),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'alert_threshold_value'.tr(args: [m.seuil.toString()]),
                      style: TextStyle(
                        fontSize: senior ? 16 : 11,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(width: senior ? 10 : 6),

              // STOCK ET COULEUR
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: senior ? 12 : 10,
                      vertical: senior ? 9 : 5,
                    ),
                    decoration: BoxDecoration(
                      color: faible ? _dangerSoft : _successSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'stock_value'.tr(args: [m.stock.toString()]),
                      style: TextStyle(
                        fontSize: senior ? 15 : 11,
                        fontWeight: FontWeight.w600,
                        color: faible ? _danger : _primary,
                      ),
                    ),
                  ),

                  SizedBox(height: senior ? 12 : 8),

                  if (faible)
                    Text(
                      'low_stock'.tr(),
                      style: TextStyle(
                        fontSize: senior ? 14 : 10,
                        color: _danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                  SizedBox(height: senior ? 12 : 8),

                  Icon(
                    Icons.chevron_right,
                    color: _primary,
                    size: senior ? 30 : 24,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===============================
  // ICONES SELON LA FORME
  // ===============================

  IconData _iconForme(String forme) {
    switch (forme.toLowerCase()) {
      case 'sirop':
        return Icons.local_drink;

      case 'inhalateur':
        return Icons.air;

      case 'injection':
        return Icons.vaccines;

      case 'gélule':
        return Icons.medication;

      default:
        return Icons.medication_outlined;
    }
  }
}
