import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

// Couleurs partagées
const kGreen = Color(0xFF2F8F68);
const kGreenDark = Color(0xFF1F7A52);
const kRed = Color(0xFFE5484D);
const kAmber = Color(0xFFD98A1B);

// ==========================================
// CARTE D'UN MEDICAMENT
// ==========================================

class MedicamentCard extends StatelessWidget {
  final String nom;
  final String dosage;
  final String forme;
  final int stock;
  final int seuil;
  final int frequence;
  final List<String> heuresPrise;
  final String? dateDebut;
  final String? dateFin;
  final String? contact;

  const MedicamentCard({
    super.key,
    required this.nom,
    required this.dosage,
    required this.forme,
    required this.stock,
    required this.seuil,
    required this.frequence,
    required this.heuresPrise,
    this.dateDebut,
    this.dateFin,
    this.contact,
  });

  @override
  Widget build(BuildContext context) {
    final faible = stock <= seuil;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MedicamentDetailScreen(
              nom: nom,
              dosage: dosage,
              forme: forme,
              stock: stock,
              seuil: seuil,
              frequence: frequence,
              heuresPrise: heuresPrise,
              dateDebut: dateDebut,
              dateFin: dateFin,
              contact: contact,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5EE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.medication_outlined,
                color: kGreenDark,
                size: 27,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF26352D),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$dosage • $forme',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    heuresPrise.isEmpty
                        ? 'med_schedule_undefined'.tr()
                        : heuresPrise.join(' • '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: kGreenDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${'med_stock'.tr()} : $stock',
                    style: TextStyle(
                      fontSize: 12,
                      color: faible ? kRed : Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: kGreenDark, size: 26),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// PAGE DETAILS DU MEDICAMENT
// ==========================================

class MedicamentDetailScreen extends StatelessWidget {
  final String nom;
  final String dosage;
  final String forme;
  final int stock;
  final int seuil;
  final int frequence;
  final List<String> heuresPrise;
  final String? dateDebut;
  final String? dateFin;
  final String? contact;

  const MedicamentDetailScreen({
    super.key,
    required this.nom,
    required this.dosage,
    required this.forme,
    required this.stock,
    required this.seuil,
    required this.frequence,
    required this.heuresPrise,
    this.dateDebut,
    this.dateFin,
    this.contact,
  });

  @override
  Widget build(BuildContext context) {
    final faible = stock <= seuil;

    return Scaffold(
      backgroundColor: const Color(0xFFE8F5EE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // EN-TETE
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: kGreenDark,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'med_details_title'.tr(),
                      style: const TextStyle(
                        color: kGreenDark,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // CARTE PRINCIPALE
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 75,
                      height: 75,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5EE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.medication_outlined,
                        color: kGreenDark,
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      nom,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: kGreenDark,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$dosage • $forme',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // INFORMATIONS GENERALES
              Text(
                'med_general_info'.tr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: kGreenDark,
                ),
              ),
              const SizedBox(height: 10),

              _detailCard(
                icon: Icons.medication_outlined,
                titre: 'med_name'.tr(),
                valeur: nom,
              ),
              _detailCard(
                icon: Icons.science_outlined,
                titre: 'med_dosage'.tr(),
                valeur: dosage,
              ),
              _detailCard(
                icon: Icons.category_outlined,
                titre: 'med_form'.tr(),
                valeur: forme,
              ),
              _detailCard(
                icon: Icons.inventory_2_outlined,
                titre: 'med_available_quantity'.tr(),
                valeur: '$stock',
              ),
              _detailCard(
                icon: Icons.notifications_outlined,
                titre: 'med_alert_threshold'.tr(),
                valeur: '$seuil',
                valeurColor: faible ? kRed : kGreenDark,
              ),

              const SizedBox(height: 15),

              // PLANNING DE PRISE
              Text(
                'med_intake_schedule'.tr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: kGreenDark,
                ),
              ),
              const SizedBox(height: 10),

              _detailCard(
                icon: Icons.repeat,
                titre: 'med_frequency'.tr(),
                valeur: 'med_times_per_day'.tr(
                  namedArgs: {'count': frequence.toString()},
                ),
              ),

              ...List.generate(
                heuresPrise.length,
                (index) => _detailCard(
                  icon: Icons.access_time,
                  titre: 'med_intake_time'.tr(
                    namedArgs: {'number': (index + 1).toString()},
                  ),
                  valeur: heuresPrise[index],
                ),
              ),

              const SizedBox(height: 15),

              // DUREE DU TRAITEMENT
              Text(
                'med_treatment_duration'.tr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: kGreenDark,
                ),
              ),
              const SizedBox(height: 10),

              _detailCard(
                icon: Icons.calendar_today_outlined,
                titre: 'med_start_date'.tr(),
                valeur: dateDebut?.isNotEmpty == true
                    ? dateDebut!
                    : 'med_not_provided'.tr(),
              ),
              _detailCard(
                icon: Icons.event_available_outlined,
                titre: 'med_end_date'.tr(),
                valeur: dateFin?.isNotEmpty == true
                    ? dateFin!
                    : 'med_not_provided'.tr(),
              ),

              const SizedBox(height: 15),

              // CONTACT
              Text(
                'med_contact'.tr(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: kGreenDark,
                ),
              ),
              const SizedBox(height: 10),

              _detailCard(
                icon: Icons.phone_outlined,
                titre: 'med_emergency_contact'.tr(),
                valeur: contact?.isNotEmpty == true
                    ? contact!
                    : 'med_not_provided'.tr(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailCard({
    required IconData icon,
    required String titre,
    required String valeur,
    Color? valeurColor,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: kGreenDark, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  valeur,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: valeurColor ?? const Color(0xFF26352D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
