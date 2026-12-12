import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../widgets/custom_button.dart' show SeniorModeController;
import '../../data/database_helper.dart';
import '../../services/pdf_export_service.dart';
import '../../presentation/screens/auth/register_screen.dart' show AuthStore;
import '../../presentation/screens/medicaments/add_medicament_screen.dart' show MedicamentStore;

const Color _green = Color(0xFF16856B);
const Color _darkGreen = Color(0xFF12634F);
const Color _background = Color(0xFFF1F8F5);
const Color _textColor = Color(0xFF263C36);

class _ReportRowItem {
  final String dateLabel;
  final String medicineName;
  final String status;

  const _ReportRowItem({
    required this.dateLabel,
    required this.medicineName,
    required this.status,
  });
}

class RapportPdfScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onDownload;
  final VoidCallback? onShare;
  final ValueChanged<int>? onNavigate;

  const RapportPdfScreen({
    super.key,
    this.onBack,
    this.onDownload,
    this.onShare,
    this.onNavigate,
  });

  @override
  State<RapportPdfScreen> createState() => _RapportPdfScreenState();
}

class _RapportPdfScreenState extends State<RapportPdfScreen> {
  final PdfExportService _pdfService = const PdfExportService();

  bool _loading = true;
  BilanObservance? _bilan;
  List<_ReportRowItem> _rows = const [];

  @override
  void initState() {
    super.initState();
    _loadReportData();
  }

  /// Construit l'heure prévue du jour de la prise à partir de "HH:mm".
  DateTime _heurePrevue(DateTime jour, String heurePrise) {
    final parts = heurePrise.split(':');
    if (parts.length == 2) {
      final hh = int.tryParse(parts[0]);
      final mm = int.tryParse(parts[1]);
      if (hh != null && mm != null) {
        return DateTime(jour.year, jour.month, jour.day, hh, mm);
      }
    }
    return jour;
  }

  Future<void> _loadReportData() async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;
      final userId = await MedicamentStore.instance.resolveActiveUserId(db);
      final currentName = AuthStore.instance.currentUser?.nom.trim() ?? '';
      final patientName =
          currentName.isNotEmpty ? currentName : 'Patient MediTrack';

      final medsRaw = await dbHelper.getMedicamentsByUser(userId);
      final histRaw = await dbHelper.getHistoriqueCompletByUser(userId);

      final List<PdfMedicament> pdfMeds = medsRaw.map((m) {
        return PdfMedicament(
          id: '${m['id'] ?? ''}',
          nom: '${m['nom'] ?? ''}',
          dosage: '${m['dosage'] ?? ''}',
        );
      }).toList();

      final List<Map<String, Object?>> allTraitements = [];
      for (final m in medsRaw) {
        final medId = m['id'] as int?;
        if (medId != null) {
          final ts = await dbHelper.getTraitementsByMedicament(medId);
          for (final t in ts) {
            allTraitements.add(Map<String, Object?>.from(t));
          }
        }
      }

      final traitementToMed = <String, String>{
        for (final t in allTraitements) '${t['id']}': '${t['medicament_id']}',
      };

      final List<PdfPrise> prises = [];
      final List<_ReportRowItem> rows = [];

      for (final item in histRaw) {
        final map = Map<String, Object?>.from(item);
        final dt = DateTime.tryParse('${map['date_heure'] ?? ''}')?.toLocal();
        final statut = '${map['statut'] ?? 'PRIS'}'.toUpperCase();
        final medNom = '${map['medicament_nom'] ?? ''}';
        final dosage = '${map['dosage'] ?? ''}';
        final heurePrise = '${map['heure_prise'] ?? ''}';
        final traitId = '${map['traitement_id'] ?? ''}';
        final medId = traitementToMed[traitId] ?? medNom;

        if (dt == null) continue;

        final isLate = statut == 'RETARD' || statut == 'EN_RETARD';
        final isMissed =
            statut == 'MANQUE' || statut == 'OUBLIEE' || statut == 'MISSED';

        prises.add(
          PdfPrise(
            medicamentId: medId,
            heurePrevue: _heurePrevue(dt, heurePrise),
            heureValidation: isMissed ? null : dt,
          ),
        );

        final jj = dt.day.toString().padLeft(2, '0');
        final mm = dt.month.toString().padLeft(2, '0');
        final hh = dt.hour.toString().padLeft(2, '0');
        final min = dt.minute.toString().padLeft(2, '0');

        final statusLabel =
            isMissed ? 'Manquée' : (isLate ? 'En retard' : 'À l\'heure');

        rows.add(
          _ReportRowItem(
            dateLabel: '$jj/$mm/${dt.year} $hh:$min',
            medicineName: dosage.isEmpty ? medNom : '$medNom ($dosage)',
            status: statusLabel,
          ),
        );
      }

      final now = DateTime.now();
      final dateDebut = DateTime(now.year, now.month, now.day).subtract(
        const Duration(days: 30),
      );
      final dateFin = DateTime(now.year, now.month, now.day);

      final bilan = _pdfService.calculerBilan(
        nomPatient: patientName,
        dateDebut: dateDebut,
        dateFin: dateFin,
        medicaments: pdfMeds,
        prises: prises,
        maintenant: now,
      );

      if (!mounted) return;
      setState(() {
        _bilan = bilan;
        _rows = rows;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Erreur chargement rapport: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _handleDownload() async {
    if (widget.onDownload != null) {
      widget.onDownload!.call();
      return;
    }
    if (_bilan == null) return;
    try {
      await _pdfService.apercu(_bilan!);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF error: $e'),
          backgroundColor: _darkGreen,
        ),
      );
    }
  }

  Future<void> _handleShare() async {
    if (widget.onShare != null) {
      widget.onShare!.call();
      return;
    }
    if (_bilan == null) return;
    try {
      await _pdfService.partager(_bilan!);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share error: $e'),
          backgroundColor: _darkGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final taux = _bilan?.global.tauxObservance;
    final rateText = _loading || taux == null || (_bilan?.global.prevues == 0)
        ? '-- %'
        : '${taux.toStringAsFixed(1)} %';

    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, isSenior, child) {
        final double scale = isSenior ? 1.2 : 1.0;

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            toolbarHeight: 56 * scale,
            backgroundColor: _background,
            elevation: 0,
            leading: IconButton(
              onPressed: widget.onBack ?? () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                color: _textColor,
                size: 20 * scale,
              ),
            ),
            title: Text(
              'report_pdf_title'.tr(),
              style: TextStyle(
                color: _textColor,
                fontSize: 21 * scale,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(18 * scale),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20 * scale),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22 * scale),
                      boxShadow: [
                        BoxShadow(
                          color: _green.withValues(alpha: 0.08),
                          blurRadius: 18 * scale,
                          offset: Offset(0, 6 * scale),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 58 * scale,
                          height: 58 * scale,
                          decoration: BoxDecoration(
                            color: _green.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/login.png',
                              width: 58 * scale,
                              height: 58 * scale,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        SizedBox(height: 10 * scale),
                        Text(
                          'MediTrack',
                          style: TextStyle(
                            fontSize: 23 * scale,
                            fontWeight: FontWeight.bold,
                            color: _textColor,
                          ),
                        ),
                        SizedBox(height: 4 * scale),
                        Text(
                          'report_adherence'.tr(),
                          style: TextStyle(
                            fontSize: 15 * scale,
                            color: Colors.grey,
                          ),
                        ),
                        SizedBox(height: 24 * scale),
                        Text(
                          'report_adherence_rate'.tr(),
                          style: TextStyle(
                            fontSize: 15 * scale,
                            color: _textColor,
                          ),
                        ),
                        SizedBox(height: 6 * scale),
                        Text(
                          rateText,
                          style: TextStyle(
                            fontSize: 34 * scale,
                            fontWeight: FontWeight.bold,
                            color: _green,
                          ),
                        ),
                        SizedBox(height: 18 * scale),
                        Container(
                          height: 105 * scale,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: _background.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12 * scale),
                          ),
                          child: Icon(
                            Icons.bar_chart_rounded,
                            color: _green,
                            size: 45 * scale,
                          ),
                        ),
                        SizedBox(height: 24 * scale),
                        _MedicineTable(scale: scale, rows: _rows),
                        SizedBox(height: 24 * scale),
                        Container(
                          width: double.infinity,
                          height: 90 * scale,
                          decoration: BoxDecoration(
                            color: _background,
                            borderRadius: BorderRadius.circular(12 * scale),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.description_outlined,
                                color: _green,
                                size: 32 * scale,
                              ),
                              SizedBox(height: 6 * scale),
                              Text(
                                'report_preview'.tr(),
                                style: TextStyle(
                                  fontSize: 12 * scale,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 22 * scale),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52 * scale,
                          child: OutlinedButton(
                            onPressed: _handleDownload,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _darkGreen,
                              side: BorderSide(
                                color: _green,
                                width: 1.5 * scale,
                              ),
                              padding: EdgeInsets.symmetric(
                                vertical: 15 * scale,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30 * scale),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.download_rounded, size: 19 * scale),
                                SizedBox(width: 5 * scale),
                                Flexible(
                                  child: Text(
                                    'report_download'.tr(),
                                    style: TextStyle(
                                      fontSize: 12 * scale,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12 * scale),
                      Expanded(
                        child: SizedBox(
                          height: 52 * scale,
                          child: ElevatedButton(
                            onPressed: _handleShare,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _darkGreen,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                vertical: 15 * scale,
                              ),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30 * scale),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.share_rounded, size: 19 * scale),
                                SizedBox(width: 5 * scale),
                                Flexible(
                                  child: Text(
                                    'report_share'.tr(),
                                    style: TextStyle(
                                      fontSize: 12 * scale,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24 * scale),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _NavigationItem(
                        icon: Icons.home_outlined,
                        label: 'report_nav_home'.tr(),
                        scale: scale,
                        onTap: () => widget.onNavigate?.call(0),
                      ),
                      _NavigationItem(
                        icon: Icons.medication_outlined,
                        label: 'report_nav_medicines'.tr(),
                        scale: scale,
                        onTap: () => widget.onNavigate?.call(1),
                      ),
                      _NavigationItem(
                        icon: Icons.insert_drive_file_outlined,
                        label: 'report_nav_report'.tr(),
                        scale: scale,
                        selected: true,
                        onTap: () => widget.onNavigate?.call(2),
                      ),
                      _NavigationItem(
                        icon: Icons.person_outline,
                        label: 'report_nav_profile'.tr(),
                        scale: scale,
                        onTap: () => widget.onNavigate?.call(3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MedicineTable extends StatelessWidget {
  final double scale;
  final List<_ReportRowItem> rows;

  const _MedicineTable({required this.scale, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            vertical: 12 * scale,
            horizontal: 6 * scale,
          ),
          decoration: BoxDecoration(
            color: _background,
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8 * scale),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  'report_date'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12 * scale,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'report_medicine'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12 * scale,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  'report_status'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12 * scale,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (rows.isEmpty)
          Container(
            height: 130 * scale,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Text(
              'report_no_data'.tr(),
              style: TextStyle(color: Colors.grey, fontSize: 12 * scale),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows.length,
            separatorBuilder: (context, index) =>
                Divider(height: 1, color: Colors.grey.shade200),
            itemBuilder: (context, i) {
              final r = rows[i];
              return Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 10 * scale,
                  horizontal: 6 * scale,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        r.dateLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11 * scale, color: _textColor),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        r.medicineName,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11 * scale, color: _textColor),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        r.status,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11 * scale,
                          fontWeight: FontWeight.w600,
                          color: r.status == 'En retard'
                              ? const Color(0xFFE08A00)
                              : (r.status == 'Manquée'
                                    ? Colors.red
                                    : _green),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double scale;

  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.scale,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _green : Colors.grey;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12 * scale),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 8 * scale,
          vertical: 6 * scale,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24 * scale),
            SizedBox(height: 4 * scale),
            Text(
              label,
              style: TextStyle(
                fontSize: 10 * scale,
                color: color,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}