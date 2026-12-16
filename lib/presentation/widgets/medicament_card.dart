import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';

import 'dart:ui' as ui;

const kGreen = Color(0xFF2F8F68);
const kGreenDark = Color(0xFF1F7A52);
const kRed = Color(0xFFE5484D);
const kAmber = Color(0xFFD98A1B);
const _mintBackground = Color(0xFFE8F5EE);

typedef MedicamentSaveCallback = Future<bool> Function(
  Map<String, String> updatedData,
);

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
  final MedicamentSaveCallback? onSave;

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
    this.onSave,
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
              onSave: onSave,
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
                color: _mintBackground,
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

// ============================================================
// MEDICAMENT DETAIL SCREEN
// ============================================================

class MedicamentDetailScreen extends StatefulWidget {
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
  final MedicamentSaveCallback? onSave;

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
    this.onSave,
  });

  @override
  State<MedicamentDetailScreen> createState() => _MedicamentDetailScreenState();
}

class _MedicamentDetailScreenState extends State<MedicamentDetailScreen> {
  late String _nom;
  late String _dosage;
  late String _forme;
  late int _stock;
  late int _seuil;
  late int _frequence;
  late List<String> _heuresPrise;

  String? _dateDebut;
  String? _dateFin;
  String? _contact;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nom = widget.nom;
    _dosage = widget.dosage;
    _forme = widget.forme;
    _stock = widget.stock;
    _seuil = widget.seuil;
    _frequence = widget.frequence;
    _heuresPrise = List<String>.from(widget.heuresPrise);
    _dateDebut = widget.dateDebut;
    _dateFin = widget.dateFin;
    _contact = widget.contact;
  }

  Future<void> _ouvrirModification() async {
    if (_isSaving) return;

    final edited = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => MedicamentEditScreen(
          nom: _nom,
          dosage: _dosage,
          forme: _forme,
          stock: _stock,
          seuil: _seuil,
          frequence: _frequence,
          heuresPrise: _heuresPrise,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          contact: _contact,
        ),
      ),
    );

    if (!mounted || edited == null) return;

    if (widget.onSave == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('save_callback_missing'.tr())));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final saved = await widget.onSave!(edited);

      if (!mounted) return;

      if (saved) {
        setState(() {
          _nom = edited['nom'] ?? _nom;
          _dosage = edited['dosage'] ?? _dosage;
          _forme = edited['forme'] ?? _forme;

          _stock = int.tryParse(edited['quantite'] ?? '') ?? _stock;

          _seuil = int.tryParse(edited['seuil'] ?? '') ?? _seuil;

          _frequence = int.tryParse(edited['frequence'] ?? '') ?? _frequence;

          _heuresPrise = (edited['heures'] ?? '')
              .split('|')
              .where((value) => value.trim().isNotEmpty)
              .toList();

          _dateDebut = edited['dateDebut'];
          _dateFin = edited['dateFin'];
          _contact = edited['contact'];

          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('medicine_updated_successfully'.tr())),
        );
      } else {
        setState(() => _isSaving = false);

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('medicine_update_failed'.tr())));
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'medicine_update_error'.tr(namedArgs: {'error': error.toString()}),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final faible = _stock <= _seuil;

    return Scaffold(
      backgroundColor: _mintBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                        color: _mintBackground,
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
                      _nom,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: kGreenDark,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$_dosage • $_forme',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              _sectionTitle('med_general_info'.tr()),

              _detailCard(
                icon: Icons.medication_outlined,
                titre: 'med_name'.tr(),
                valeur: _nom,
              ),

              _detailCard(
                icon: Icons.science_outlined,
                titre: 'med_dosage'.tr(),
                valeur: _dosage,
              ),

              _detailCard(
                icon: Icons.category_outlined,
                titre: 'med_form'.tr(),
                valeur: _forme,
              ),

              _detailCard(
                icon: Icons.inventory_2_outlined,
                titre: 'med_available_quantity'.tr(),
                valeur: '$_stock',
              ),

              _detailCard(
                icon: Icons.notifications_outlined,
                titre: 'med_alert_threshold'.tr(),
                valeur: '$_seuil',
                valeurColor: faible ? kRed : kGreenDark,
              ),

              const SizedBox(height: 15),

              _sectionTitle('med_intake_schedule'.tr()),

              _detailCard(
                icon: Icons.repeat,
                titre: 'med_frequency'.tr(),
                valeur: 'med_times_per_day'.tr(
                  namedArgs: {'count': _frequence.toString()},
                ),
              ),

              ...List.generate(
                _heuresPrise.length,
                (index) => _detailCard(
                  icon: Icons.access_time,
                  titre: 'med_intake_time'.tr(
                    namedArgs: {'number': (index + 1).toString()},
                  ),
                  valeur: _heuresPrise[index],
                ),
              ),

              const SizedBox(height: 15),

              _sectionTitle('med_treatment_duration'.tr()),

              _detailCard(
                icon: Icons.calendar_today_outlined,
                titre: 'med_start_date'.tr(),
                valeur: _dateDebut?.isNotEmpty == true
                    ? _dateDebut!
                    : 'med_not_provided'.tr(),
              ),

              _detailCard(
                icon: Icons.event_available_outlined,
                titre: 'med_end_date'.tr(),
                valeur: _dateFin?.isNotEmpty == true
                    ? _dateFin!
                    : 'med_not_provided'.tr(),
              ),

              const SizedBox(height: 15),

              _sectionTitle('med_contact'.tr()),

              _detailCard(
                icon: Icons.phone_outlined,
                titre: 'med_emergency_contact'.tr(),
                valeur: _contact?.isNotEmpty == true
                    ? _contact!
                    : 'med_not_provided'.tr(),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _ouvrirModification,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.edit_outlined),
                  label: Text(_isSaving ? 'saving'.tr() : 'edit_button'.tr()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreenDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: kGreenDark,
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

// ============================================================
// MEDICAMENT EDIT SCREEN
// ============================================================

class MedicamentEditScreen extends StatefulWidget {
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

  const MedicamentEditScreen({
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
  State<MedicamentEditScreen> createState() => _MedicamentEditScreenState();
}

class _MedicamentEditScreenState extends State<MedicamentEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomCtrl;
  late final TextEditingController _dosageCtrl;
  late final TextEditingController _formeCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _seuilCtrl;
  late final TextEditingController _frequenceCtrl;
  late final TextEditingController _heuresCtrl;
  late final TextEditingController _dateDebutCtrl;
  late final TextEditingController _dateFinCtrl;
  late final TextEditingController _contactCtrl;

  @override
  void initState() {
    super.initState();

    _nomCtrl = TextEditingController(text: widget.nom);
    _dosageCtrl = TextEditingController(text: widget.dosage);
    _formeCtrl = TextEditingController(text: widget.forme);
    _stockCtrl = TextEditingController(text: widget.stock.toString());
    _seuilCtrl = TextEditingController(text: widget.seuil.toString());
    _frequenceCtrl = TextEditingController(text: widget.frequence.toString());
    _heuresCtrl = TextEditingController(text: widget.heuresPrise.join(' | '));
    _dateDebutCtrl = TextEditingController(text: widget.dateDebut ?? '');
    _dateFinCtrl = TextEditingController(text: widget.dateFin ?? '');
    _contactCtrl = TextEditingController(text: widget.contact ?? '');
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _dosageCtrl.dispose();
    _formeCtrl.dispose();
    _stockCtrl.dispose();
    _seuilCtrl.dispose();
    _frequenceCtrl.dispose();
    _heuresCtrl.dispose();
    _dateDebutCtrl.dispose();
    _dateFinCtrl.dispose();
    _contactCtrl.dispose();

    super.dispose();
  }

  // ==========================================================
  // VALIDATION
  // ==========================================================

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'validation_required'.tr(namedArgs: {'field': label});
    }

    return null;
  }

  String? _validNumber(String? value, String label, {int minimum = 0}) {
    final number = int.tryParse((value ?? '').trim());

    if (number == null || number < minimum) {
      return 'validation_number_min'.tr(
        namedArgs: {'field': label, 'minimum': minimum.toString()},
      );
    }

    return null;
  }

  String? _validHours(String? value) {
    final input = (value ?? '').trim();

    if (input.isEmpty) return null;

    final hours = input
        .split(RegExp(r'\s*[|,;]\s*'))
        .where((item) => item.isNotEmpty);

    for (final hour in hours) {
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(hour)) {
        return 'validation_hours_format'.tr();
      }
    }

    return null;
  }

  // ==========================================================
  // SAVE
  // ==========================================================

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final heures = _heuresCtrl.text
        .split(RegExp(r'\s*[|,;]\s*'))
        .where((value) => value.trim().isNotEmpty)
        .map((value) => value.trim())
        .toList();

    final frequence = int.tryParse(_frequenceCtrl.text.trim()) ?? 1;

    if (heures.length != frequence) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'validation_hours_count'.tr(
              namedArgs: {'count': frequence.toString()},
            ),
          ),
        ),
      );
      return;
    }

    final data = <String, String>{
      'nom': _nomCtrl.text.trim(),
      'dosage': _dosageCtrl.text.trim(),
      'forme': _formeCtrl.text.trim(),
      'quantite': _stockCtrl.text.trim(),
      'seuil': _seuilCtrl.text.trim(),
      'contact': _contactCtrl.text.trim(),
      'heure': heures.isEmpty ? '' : heures.first,
      'frequence': _frequenceCtrl.text.trim(),
      'heures': heures.join('|'),
      'dateDebut': _dateDebutCtrl.text.trim(),
      'dateFin': _dateFinCtrl.text.trim(),
    };

    Navigator.pop(context, data);
  }

  // ==========================================================
  // FORM FIELD
  // ==========================================================

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          prefixIcon: Icon(icon, color: kGreenDark),
          filled: true,
          fillColor: _mintBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          errorMaxLines: 2,
        ),
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';

    return Directionality(
      textDirection: isArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _mintBackground,
        appBar: AppBar(
          backgroundColor: _mintBackground,
          foregroundColor: kGreenDark,
          elevation: 0,
          title: Text(
            'edit_medicine_title'.tr(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _field(
                  controller: _nomCtrl,
                  label: 'medicine_name'.tr(),
                  icon: Icons.medication_outlined,
                  validator: (value) => _required(value, 'medicine_name'.tr()),
                ),

                _field(
                  controller: _dosageCtrl,
                  label: 'dosage'.tr(),
                  icon: Icons.science_outlined,
                  validator: (value) => _required(value, 'dosage'.tr()),
                ),

                _field(
                  controller: _formeCtrl,
                  label: 'form'.tr(),
                  icon: Icons.category_outlined,
                  validator: (value) => _required(value, 'form'.tr()),
                ),

                _field(
                  controller: _stockCtrl,
                  label: 'available_stock'.tr(),
                  icon: Icons.inventory_2_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) =>
                      _validNumber(value, 'available_stock'.tr()),
                ),

                _field(
                  controller: _seuilCtrl,
                  label: 'alert_threshold'.tr(),
                  icon: Icons.notifications_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) =>
                      _validNumber(value, 'alert_threshold'.tr()),
                ),

                _field(
                  controller: _frequenceCtrl,
                  label: 'frequency_per_day'.tr(),
                  icon: Icons.repeat,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) =>
                      _validNumber(value, 'frequency_per_day'.tr(), minimum: 1),
                ),

                _field(
                  controller: _heuresCtrl,
                  label: 'intake_hours'.tr(),
                  icon: Icons.access_time,
                  validator: _validHours,
                  helper: 'hours_format_helper'.tr(),
                ),

                _field(
                  controller: _dateDebutCtrl,
                  label: 'start_date_format'.tr(),
                  icon: Icons.calendar_today_outlined,
                ),

                _field(
                  controller: _dateFinCtrl,
                  label: 'end_date_format'.tr(),
                  icon: Icons.event_available_outlined,
                ),

                _field(
                  controller: _contactCtrl,
                  label: 'emergency_contact'.tr(),
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 8),

                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save_outlined),
                    label: Text('save_changes'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kGreenDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
