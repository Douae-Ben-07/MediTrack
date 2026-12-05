import 'package:flutter/material.dart';

import '../../widgets/custom_button.dart';
import '../medicaments/medicament_list_screen.dart';

// ───────────────────────── Couleurs ─────────────────────────
const kBg = Color(0xFFEEF7F2);
const kGreen = Color(0xFF2F8F68);
const kGreenDark = Color(0xFF1F7A52);
const kRed = Color(0xFFE5484D);
const kAmber = Color(0xFFD98A1B);
const kChip = Color(0xFFE3ECE7);

// ───────────────────────── Modèle ─────────────────────────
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

// ───────────────────────── Écran Historique ─────────────────────────
class HistoriqueScreen extends StatefulWidget {
  /// Optionnel : si null, l'écran lit directement PriseStore
  /// (et se met à jour automatiquement).
  final List<Prise>? prises;
  final VoidCallback? onBack;

  const HistoriqueScreen({super.key, this.prises, this.onBack});

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  PriseStatus? _filtre;

  @override
  Widget build(BuildContext context) {
    // Se reconstruit à chaque changement dans PriseStore
    return ListenableBuilder(
      listenable: PriseStore.instance,
      builder: (context, _) {
        final source = widget.prises ?? PriseStore.instance.prises;

        // Plus récentes en premier
        final triees = [...source]..sort((a, b) => b.date.compareTo(a.date));

        final liste = _filtre == null
            ? triees
            : triees.where((p) => p.statut == _filtre).toList();

        return ValueListenableBuilder<bool>(
          valueListenable: SeniorModeController.isSenior,
          builder: (context, senior, child) {
            return Scaffold(
              backgroundColor: kBg,
              bottomNavigationBar: _bottomNav(),
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    senior ? 22 : 16,
                    senior ? 20 : 12,
                    senior ? 22 : 16,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Titre
                      Row(
                        children: [
                          if (widget.onBack != null)
                            IconButton(
                              onPressed: widget.onBack,
                              icon: Icon(
                                Icons.chevron_left,
                                color: kGreenDark,
                                size: senior ? 42 : 30,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              'Historique des prises',
                              style: TextStyle(
                                fontSize: senior ? 27 : 20,
                                fontWeight: FontWeight.w700,
                                color: kGreenDark,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: senior ? 22 : 12),

                      // Filtres
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _chip('Tout', null, senior),
                            _chip('Réussies', PriseStatus.reussie, senior),
                            _chip('Oubliées', PriseStatus.oubliee, senior),
                            _chip('En retard', PriseStatus.enRetard, senior),
                          ],
                        ),
                      ),

                      SizedBox(height: senior ? 28 : 20),

                      // Liste
                      Expanded(
                        child: liste.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.history,
                                      size: senior ? 75 : 55,
                                      color: kGreen,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Aucune prise à afficher',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: senior ? 22 : 16,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: liste.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: senior ? 20 : 14),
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

  // ───────────────────────── Filtre ─────────────────────────
  Widget _chip(String label, PriseStatus? valeur, bool senior) {
    final actif = _filtre == valeur;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filtre = valeur),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: senior ? 20 : 14,
            vertical: senior ? 13 : 7,
          ),
          decoration: BoxDecoration(
            color: actif ? kGreenDark : kChip,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: senior ? 18 : 13,
              fontWeight: FontWeight.w700,
              color: actif ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Barre de navigation ─────────────────────────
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
            onTap: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          _navItem(
            Icons.medication_outlined,
            'Médicament',
            onTap: () {
              // Pile = [Accueil, Médicaments]
              Navigator.of(context).popUntil((route) => route.isFirst);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MedicamentListScreen()),
              );
            },
          ),
          _navItem(Icons.calendar_month_outlined, 'Historique', selected: true),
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
}

// ───────────────────────── Carte d'une prise ─────────────────────────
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
        texte = 'Prise effectuée';
        break;

      case PriseStatus.oubliee:
        couleur = kRed;
        icone = Icons.close;
        texte = 'Oubliée';
        break;

      case PriseStatus.enRetard:
        couleur = kAmber;
        icone = Icons.priority_high;
        texte = 'En retard';
        break;
    }

    final d = prise.date;
    final dateTxt =
        '${_two(d.day)}/${_two(d.month)} - ${_two(d.hour)}:${_two(d.minute)}';

    return Container(
      padding: EdgeInsets.all(senior ? 22 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
            radius: senior ? 27 : 18,
            backgroundColor: couleur,
            child: Icon(icone, color: Colors.white, size: senior ? 30 : 20),
          ),
          SizedBox(width: senior ? 18 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateTxt,
                  style: TextStyle(
                    fontSize: senior ? 22 : 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  prise.medicament,
                  style: TextStyle(
                    fontSize: senior ? 19 : 14,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(icone, size: senior ? 21 : 13, color: couleur),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        texte,
                        style: TextStyle(
                          fontSize: senior ? 17 : 12,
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

// ───────────────────────── Stockage partagé des prises ─────────────────────────
// ⚠️ En mémoire seulement : les données disparaissent à la fermeture
// de l'application (le stockage permanent vient à l'étape suivante).
class PriseStore extends ChangeNotifier {
  PriseStore._();

  static final PriseStore instance = PriseStore._();

  final List<Prise> _prises = [];

  List<Prise> get prises => List.unmodifiable(_prises);

  /// Nombre de prises réussies
  int get nbReussies =>
      _prises.where((p) => p.statut == PriseStatus.reussie).length;

  /// Nombre total de prises enregistrées
  int get nbTotal => _prises.length;

  /// Taux d'observance en % (0 à 100)
  int get tauxObservance =>
      _prises.isEmpty ? 0 : (nbReussies * 100 / _prises.length).round();

  /// Cette prise (même médicament, même date/heure) est-elle réussie ?
  bool estPrise(String medicament, DateTime date) {
    return _prises.any(
      (p) =>
          p.medicament == medicament &&
          p.date == date &&
          p.statut == PriseStatus.reussie,
    );
  }

  void ajouter(Prise prise) {
    _prises.removeWhere(
      (p) => p.medicament == prise.medicament && p.date == prise.date,
    );

    _prises.add(prise);
    notifyListeners();
  }

  void supprimer(DateTime date, String medicament) {
    _prises.removeWhere((p) => p.medicament == medicament && p.date == date);
    notifyListeners();
  }
}
