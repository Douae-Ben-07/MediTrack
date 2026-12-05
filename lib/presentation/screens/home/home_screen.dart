import 'package:flutter/material.dart';

import '../medicaments/add_medicament_screen.dart';
import '../medicaments/medicament_list_screen.dart';
import '../../widgets/custom_button.dart';
import '../history/history_screen.dart';
import '../medicaments/planing_screen.dart';
import '../medicaments/statistiques.dart';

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

  // ---------- Navigation ----------

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what : bientôt disponible')));
  }

  void _run(VoidCallback? cb, String name) {
    if (cb != null) {
      cb();
    } else {
      _soon(name);
    }
  }

  Future<void> _ouvrirAjouterMedicament() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicamentScreen()),
    );

    if (!mounted) return;

    if (result != null) {
      _ouvrirMesMedicaments();
    }
  }

  void _ouvrirPlanning() {
    _push(const PlanningScreen());
  }

  void _ouvrirMesMedicaments() {
    _push(const MedicamentListScreen());
  }

  void _ouvrirHistorique() {
    if (widget.onHistorique != null) {
      widget.onHistorique!();
      return;
    }

    _push(HistoriqueScreen(onBack: () => Navigator.of(context).pop()));
  }

  // Ouvrir directement la page Statistiques
  void _ouvrirStatistiques() {
    _push(const StatistiquesScreen());
  }

  // ---------- Build ----------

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
                      'Bonjour ${widget.userName}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: green,
                      ),
                    ),

                    const Text(
                      "Prenez soin de votre santé aujourd'hui",
                      style: TextStyle(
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

                    const Row(
                      children: [
                        Icon(Icons.dashboard, color: green, size: 20),
                        SizedBox(width: 6),
                        Text(
                          'Mes fonctionnalités',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Ligne 1 : Médicaments et Planning
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.medication_outlined,
                            'Médicaments',
                            'Voir vos traitements',
                            onTap: _ouvrirMesMedicaments,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _featureCard(
                            Icons.calendar_month,
                            'Mon planning',
                            'Horaire des prises',
                            onTap: _ouvrirPlanning,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Ligne 2 : QR Code et Statistiques
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.qr_code_scanner,
                            'QR Code',
                            'Scanner un médicament',
                            onTap: () => _run(widget.onQrCode, 'Scanner'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _featureCard(
                            Icons.bar_chart,
                            'Statistiques',
                            'Suivi des prises',
                            onTap: _ouvrirStatistiques,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Ligne 3 : Rapport PDF et Mode Senior
                    Row(
                      children: [
                        Expanded(
                          child: _featureCard(
                            Icons.picture_as_pdf,
                            'Rapport PDF',
                            'Générer un rapport',
                            iconColor: Colors.red,
                            onTap: () =>
                                _run(widget.onRapportPdf, 'Rapport PDF'),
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

            bottomNavigationBar: _bottomNav(),
          ),
        );
      },
    );
  }

  // ---------- Header ----------

  Widget _header() {
    return Row(
      children: [
        Image.asset(
          'assets/images/loginc.png',
          width: 56,
          height: 56,
          errorBuilder: (_, __, ___) => Container(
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

        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => _run(widget.onNotifications, 'Notifications'),
              icon: const Icon(
                Icons.notifications_none,
                color: textColor,
                size: 30,
              ),
            ),

            Positioned(
              right: 6,
              top: 6,
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '2',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- Prochaine prise ----------

  Widget _prochainePriseCard() {
    return AnimatedBuilder(
      animation: MedicamentStore.instance,
      builder: (context, _) {
        final items = MedicamentStore.instance.items;

        final MedicamentItem? first = items.isEmpty ? null : items.first;

        final String nom = first == null
            ? 'Aucun médicament'
            : (first.dosage.isEmpty
                  ? first.nom
                  : '${first.nom} ${first.dosage}');

        final String detail = first == null
            ? 'Ajoutez votre premier traitement'
            : (first.prochainePrise == null
                  ? 'Aucune prise programmée'
                  : "Aujourd'hui – ${first.prochainePrise}");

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
                    const Text(
                      'Prochaine prise',
                      style: TextStyle(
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
                  child: const Text(
                    'À Prendre',
                    style: TextStyle(color: green, fontSize: 10),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ---------- Ajouter médicament ----------

  Widget _ajouterButton() {
    return Material(
      color: darkGreen,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: _ouvrirAjouterMedicament,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white),

              Expanded(
                child: Column(
                  children: [
                    Text(
                      'Ajouter un médicament',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      'Ajouter un nouveau traitement',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(Icons.add_circle_outline, size: 24, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Rapport de suivi ----------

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
              const Text(
                'Rapport de suivi',
                style: TextStyle(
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

                        const Text(
                          'Taux de prise effective',
                          style: TextStyle(fontSize: 10, color: textColor),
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
                          '${store.nbReussies} / ${store.nbTotal} prises',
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

  // ---------- Barre de navigation ----------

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
          _navItem(Icons.home_outlined, 'Accueil', selected: true),
          _navItem(
            Icons.medication_outlined,
            'Médicament',
            onTap: _ouvrirMesMedicaments,
          ),
          _navItem(
            Icons.calendar_month_outlined,
            'Historique',
            onTap: _ouvrirHistorique,
          ),
          _navItem(
            Icons.person_outline,
            'Profil',
            onTap: () => _run(widget.onProfil, 'Profil'),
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
            Icon(icon, color: green, size: 22),

            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.black),
            ),

            const SizedBox(height: 2),

            Container(
              height: 2,
              width: 26,
              color: selected ? green : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Cartes fonctionnalités ----------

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
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 22),

              const SizedBox(width: 6),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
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
    );
  }

  // ---------- Mode Senior ----------

  Widget _seniorCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: green.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.accessibility_new, color: green, size: 24),

          const SizedBox(width: 8),

          const Expanded(
            child: Text(
              'Mode Senior',
              style: TextStyle(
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
              activeColor: green,
              onChanged: (value) {
                setState(() {
                  seniorMode = value;
                });

                SeniorModeController.setSeniorMode(value);
                widget.onSeniorChanged?.call(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}
