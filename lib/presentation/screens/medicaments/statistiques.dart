import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../history/history_screen.dart' show Prise, PriseStatus, PriseStore;

// ───────────────────────── Couleurs ─────────────────────────
const _kBg = Color(0xFFEAF5EF);
const _kGreen = Color(0xFF2F8F68);
const _kGreenDark = Color(0xFF1F7A52);
const _kTitle = Color(0xFF0F5A3C);
const _kChip = Color(0xFFE6ECE9);

// Les nuances des barres
const _kBarColors = [
  Color(0xFF63C5A5),
  Color(0xFFA6EDD3),
  Color(0xFFA6EDD3),
  Color(0xFFA6EDD3),
  Color(0xFF57BF94),
  Color(0xFF379068),
  Color(0xFF8CE5C0),
];

enum _Periode { sept, trente, troisMois }

class _Bucket {
  final String label;
  int total = 0;
  int done = 0;

  _Bucket(this.label);

  double get taux => total == 0 ? 0 : done / total;
}

// ───────────────────────── Écran Statistiques ─────────────────────────
class StatistiquesScreen extends StatefulWidget {
  final List<Prise>? prises;
  final VoidCallback? onBack;

  const StatistiquesScreen({super.key, this.prises, this.onBack});

  @override
  State<StatistiquesScreen> createState() => _StatistiquesScreenState();
}

class _StatistiquesScreenState extends State<StatistiquesScreen> {
  static const _jours = [
    'stat_mon',
    'stat_tue',
    'stat_wed',
    'stat_thu',
    'stat_fri',
    'stat_sat',
    'stat_sun',
  ];

  static const _mois = [
    'stat_jan',
    'stat_feb',
    'stat_mar',
    'stat_apr',
    'stat_may',
    'stat_jun',
    'stat_jul',
    'stat_aug',
    'stat_sep',
    'stat_oct',
    'stat_nov',
    'stat_dec',
  ];

  _Periode _periode = _Periode.sept;

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Calcule les barres selon la période choisie
  List<_Bucket> _buckets() {
    final prises = widget.prises ?? PriseStore.instance.prises;
    final today = _day(DateTime.now());

    late final List<_Bucket> buckets;
    late final int Function(DateTime) indexOf;

    switch (_periode) {
      case _Periode.sept:
        final lundi = today.subtract(Duration(days: today.weekday - 1));

        buckets = List.generate(7, (i) => _Bucket(_jours[i].tr()));

        indexOf = (d) {
          final diff = _day(d).difference(lundi).inDays;
          return (diff >= 0 && diff < 7) ? diff : -1;
        };
        break;

      case _Periode.trente:
        final debut = today.subtract(const Duration(days: 29));

        buckets = List.generate(
          5,
          (i) =>
              _Bucket('stat_week_short'.tr(namedArgs: {'number': '${i + 1}'})),
        );

        indexOf = (d) {
          final diff = _day(d).difference(debut).inDays;
          return (diff >= 0 && diff < 30) ? diff ~/ 6 : -1;
        };
        break;

      case _Periode.troisMois:
        final mois = List.generate(
          3,
          (i) => DateTime(today.year, today.month - (2 - i), 1),
        );

        buckets = mois.map((m) => _Bucket(_mois[m.month - 1].tr())).toList();

        indexOf = (d) {
          for (int i = 0; i < 3; i++) {
            if (d.year == mois[i].year && d.month == mois[i].month) {
              return i;
            }
          }
          return -1;
        };
        break;
    }

    for (final p in prises) {
      final i = indexOf(p.date);
      if (i < 0) continue;

      buckets[i].total++;

      if (p.statut == PriseStatus.reussie) {
        buckets[i].done++;
      }
    }

    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    // Se reconstruit à chaque changement dans PriseStore
    return ListenableBuilder(
      listenable: PriseStore.instance,
      builder: (context, _) {
        final buckets = _buckets();

        final total = buckets.fold<int>(0, (s, b) => s + b.total);

        final done = buckets.fold<int>(0, (s, b) => s + b.done);

        final taux = total == 0 ? 0.0 : done / total;
        final pourcent = (taux * 100).round();

        return Scaffold(
          backgroundColor: _kBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre
                  Row(
                    children: [
                      InkWell(
                        onTap:
                            widget.onBack ?? () => Navigator.maybePop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_left,
                            color: _kTitle,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'stat_title'.tr(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: _kTitle,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Taux d'observance
                  _observanceCard(taux, pourcent),

                  const SizedBox(height: 16),

                  // Filtres
                  Row(
                    children: [
                      _periodChip('stat_7_days'.tr(), _Periode.sept),
                      const SizedBox(width: 12),
                      _periodChip('stat_30_days'.tr(), _Periode.trente),
                      const SizedBox(width: 12),
                      _periodChip('stat_3_months'.tr(), _Periode.troisMois),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Graphique
                  _chartCard(buckets),

                  const SizedBox(height: 24),

                  // Prises effectuées
                  _prisesCard(done, total),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------- Carte observance ----------
  Widget _observanceCard(double taux, int pourcent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Anneau
          SizedBox(
            width: 66,
            height: 66,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 66,
                  height: 66,
                  child: CircularProgressIndicator(
                    value: taux,
                    strokeWidth: 7,
                    backgroundColor: const Color(0xFFD9EFE5),
                    valueColor: const AlwaysStoppedAnimation(_kGreen),
                  ),
                ),
                Text(
                  '$pourcent %',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kGreenDark,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'stat_adherence_rate'.tr(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$pourcent %',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: _kGreenDark,
                  ),
                ),
              ],
            ),
          ),

          _signalIcon(),
        ],
      ),
    );
  }

  Widget _signalIcon() {
    Widget bar(double h) => Container(
      width: 9,
      height: h,
      margin: const EdgeInsets.only(left: 4),
      decoration: BoxDecoration(
        color: _kGreenDark,
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [bar(14), bar(26), bar(40)],
    );
  }

  // ---------- Filtres de période ----------
  Widget _periodChip(String label, _Periode valeur) {
    final actif = _periode == valeur;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _periode = valeur),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: actif ? _kGreenDark : _kChip,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: actif ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Graphique en barres ----------
  Widget _chartCard(List<_Bucket> buckets) {
    const hauteurMax = 190.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          SizedBox(
            height: hauteurMax + 10,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (int i = 0; i < buckets.length; i++)
                  Tooltip(
                    message: '${(buckets[i].taux * 100).round()} %',
                    child: Container(
                      width: buckets.length > 5 ? 28 : 34,
                      height: buckets[i].total == 0
                          ? 4
                          : (hauteurMax * buckets[i].taux)
                                .clamp(6.0, hauteurMax)
                                .toDouble(),
                      decoration: BoxDecoration(
                        color: _kBarColors[i % _kBarColors.length],
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Container(height: 1.5, color: Colors.black87),

          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final b in buckets)
                SizedBox(
                  width: buckets.length > 5 ? 34 : 40,
                  child: Text(
                    b.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Carte "Prises effectuées" ----------
  Widget _prisesCard(int done, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFF0F9D6C),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 30),
          ),

          const SizedBox(width: 18),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'stat_completed_doses'.tr(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                '$done/$total',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
