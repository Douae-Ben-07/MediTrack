import 'package:flutter/material.dart';

import 'add_medicament_screen.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/medicament_card.dart';
import '../history/history_screen.dart';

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
  // COULEURS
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

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Médicament ajouté avec succès')),
    );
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
  // BARRE DE NAVIGATION EN BAS
  // ===============================

  Widget _bottomNav() {
    final double bas = (MediaQuery.of(context).viewPadding.bottom - 10)
        .clamp(0.0, 100.0)
        .toDouble();

    return Container(
      margin: EdgeInsets.fromLTRB(8, 0, 8, bas),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _navItem(
            Icons.home_outlined,
            'Accueil',
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          ),

          _navItem(Icons.medication_outlined, 'Médicament', selected: true),

          _navItem(
            Icons.calendar_month_outlined,
            'Historique',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoriqueScreen(
                    onBack: () => Navigator.of(context).pop(),
                  ),
                ),
              );
            },
          ),

          _navItem(
            Icons.person_outline,
            'Profil',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profil : bientôt disponible')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    IconData icon,
    String label, {
    bool selected = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFF16856B), size: 22),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.black),
            ),
            const SizedBox(height: 2),
            Container(
              height: 2,
              width: 26,
              color: selected ? const Color(0xFF16856B) : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  // ===============================
  // BUILD
  // ===============================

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
              tooltip: 'Ajouter un médicament',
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
                        'Médicaments',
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
                      'Gérez facilement vos traitements',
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
                      hintText: 'Rechercher un médicament...',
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
                ? 'Aucun médicament ajouté.'
                : 'Aucun médicament trouvé.',
            style: TextStyle(fontSize: senior ? 20 : 14, color: _textSecondary),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          if (aucunMedicament)
            Text(
              'Appuyez sur + pour ajouter un médicament.',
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
                          ? 'Prochaine prise : non définie'
                          : 'Prochaine prise : ${m.prochainePrise}',
                      style: TextStyle(fontSize: senior ? 16 : 12),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Seuil d’alerte : ${m.seuil}',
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
                      'Stock : ${m.stock}',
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
                      'Stock faible',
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
