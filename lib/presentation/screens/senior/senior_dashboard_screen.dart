import 'package:flutter/material.dart';

import '../../widgets/custom_button.dart';

/// Modèle UI simple pour le Mode Senior.
class SeniorMed {
  final String nom;
  final String dosage;
  final String heure;
  final bool pris;
  const SeniorMed({
    required this.nom,
    required this.dosage,
    required this.heure,
    this.pris = false,
  });
}

class SeniorDashboardScreen extends StatelessWidget {
  final List<SeniorMed> meds;
  final void Function(int index)? onPrendre;
  final void Function(String texte)? onEcouter;
  final VoidCallback? onQuitter;
  const SeniorDashboardScreen({
    super.key,
    required this.meds,
    this.onPrendre,
    this.onEcouter,
    this.onQuitter,
  });

  static const _fond = Color(0xFFFFFFFF);
  static const _texte = Color(0xFF000000);
  static const _vert = Color(0xFF0B5D3B); // contraste élevé sur blanc
  static const _jaune = Color(0xFFFFD84D);
  int get _prochainIndex => meds.indexWhere((m) => !m.pris);

  @override
  Widget build(BuildContext context) {
    final i = _prochainIndex;
    final prochain = i == -1 ? null : meds[i];

    return Scaffold(
      backgroundColor: _fond,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Mes médicaments',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _texte,
                    ),
                  ),
                ),
                if (onQuitter != null)
                  IconButton(
                    iconSize: 34,
                    onPressed: onQuitter,
                    icon: const Icon(Icons.close, color: _texte),
                    tooltip: 'Quitter le mode senior',
                  ),
              ],
            ),
            const SizedBox(height: 20),

            if (prochain != null) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: _jaune,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _texte, width: 3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'À prendre maintenant',
                      style: TextStyle(fontSize: 22, color: _texte),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prochain.nom,
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        color: _texte,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${prochain.dosage}  à  ${prochain.heure}',
                      style: const TextStyle(fontSize: 26, color: _texte),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                label: "J'ai pris mon médicament",
                icon: Icons.check_circle,
                senior: true,
                color: _vert,
                onPressed: onPrendre == null ? null : () => onPrendre!(i),
              ),
              const SizedBox(height: 12),
              CustomButton(
                label: 'Écouter',
                icon: Icons.volume_up,
                senior: true,
                outlined: true,
                color: _texte,
                onPressed: onEcouter == null
                    ? null
                    : () => onEcouter!(
                        'Prenez votre ${prochain.nom} ${prochain.dosage}, avec un verre d\'eau',
                      ),
              ),
            ] else
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFD9F2E3),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _vert, width: 3),
                ),
                child: const Text(
                  'Bravo ! Tout est pris pour aujourd\'hui.',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _vert,
                  ),
                ),
              ),

            const SizedBox(height: 28),
            const Text(
              "Aujourd'hui",
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _texte,
              ),
            ),
            const SizedBox(height: 12),
            ...meds.map(
              (m) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _fond,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: m.pris ? _vert : _texte, width: 2),
                ),
                child: Row(
                  children: [
                    Icon(
                      m.pris ? Icons.check_circle : Icons.access_time,
                      size: 38,
                      color: m.pris ? _vert : _texte,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.nom,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: _texte,
                            ),
                          ),
                          Text(
                            '${m.dosage}  •  ${m.heure}',
                            style: const TextStyle(fontSize: 20, color: _texte),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
