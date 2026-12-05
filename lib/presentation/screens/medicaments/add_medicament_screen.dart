import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/custom_button.dart';

// ===============================
// MODELE + STOCKAGE PARTAGE
// ===============================

class MedicamentItem {
  const MedicamentItem({
    required this.nom,
    required this.dosage,
    required this.forme,
    required this.stock,
    required this.seuil,
    this.prochainePrise,
    this.frequence = 1,
    this.heuresPrise = const [],
    this.dateDebut,
    this.dateFin,
    this.contact,
  });

  final String nom;
  final String dosage;
  final String forme;
  final int stock;
  final int seuil;

  final String? prochainePrise;
  final int frequence;
  final List<String> heuresPrise;
  final String? dateDebut;
  final String? dateFin;
  final String? contact;

  bool get stockFaible => stock <= seuil;

  // ---------- NOUVEAU : gestion de la fin du traitement ----------

  /// Convertit "dd/MM/yyyy" en DateTime.
  static DateTime? _parse(String? s) {
    if (s == null || s.isEmpty) return null;
    final p = s.split('/');
    if (p.length != 3) return null;
    final j = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final a = int.tryParse(p[2]);
    if (j == null || m == null || a == null) return null;
    return DateTime(a, m, j);
  }

  DateTime? get dateFinDT => _parse(dateFin);

  /// Le traitement est terminé quand la date de fin est dépassée
  /// (le jour de la date de fin, il est encore actif).
  bool get termine {
    final fin = dateFinDT;
    if (fin == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.isAfter(fin);
  }

  factory MedicamentItem.fromForm(Map<String, String> d) {
    final heure = d['heure'] ?? '';

    final heures = (d['heures'] ?? '')
        .split('|')
        .where((h) => h.isNotEmpty)
        .toList();

    return MedicamentItem(
      nom: d['nom'] ?? '',
      dosage: d['dosage'] ?? '',
      forme: d['forme'] ?? '',
      stock: int.tryParse(d['quantite'] ?? '') ?? 0,
      seuil: int.tryParse(d['seuil'] ?? '') ?? 0,
      prochainePrise: heure.isEmpty ? null : heure,
      frequence: int.tryParse(d['frequence'] ?? '') ?? 1,
      heuresPrise: heures,
      dateDebut: d['dateDebut'],
      dateFin: d['dateFin'],
      contact: d['contact'],
    );
  }
}

class MedicamentStore extends ChangeNotifier {
  MedicamentStore._();

  static final MedicamentStore instance = MedicamentStore._();

  final List<MedicamentItem> _items = [];

  /// Tous les médicaments (actifs + terminés)
  List<MedicamentItem> get items => List.unmodifiable(_items);

  /// NOUVEAU : médicaments dont le traitement est encore en cours
  List<MedicamentItem> get actifs => _items.where((m) => !m.termine).toList();

  /// NOUVEAU : médicaments dont le traitement est terminé (historique)
  List<MedicamentItem> get termines => _items.where((m) => m.termine).toList();

  void add(MedicamentItem item) {
    _items.add(item);
    notifyListeners();
  }
}

// ===============================
// ECRAN : AJOUTER UN MEDICAMENT
// ===============================

class AddMedicamentScreen extends StatefulWidget {
  const AddMedicamentScreen({
    super.key,
    this.initialNom,
    this.initialDosage,
    this.onSubmit,
  });

  final String? initialNom;
  final String? initialDosage;
  final void Function(Map<String, String> data)? onSubmit;

  @override
  State<AddMedicamentScreen> createState() => _AddMedicamentScreenState();
}

class _AddMedicamentScreenState extends State<AddMedicamentScreen> {
  // PALETTE
  static const Color _primary = Color(0xFF0B7A4B);
  static const Color _background = Color(0xFFE8F5EE);
  static const Color _field = Color(0xFFE3E8E5);
  static const Color _textSecondary = Color(0xFF6B7280);

  static const List<String> _formes = [
    'Comprimé',
    'Gélule',
    'Sirop',
    'Injection',
    'Inhalateur',
    'Autre',
  ];

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomCtrl;
  late final TextEditingController _dosageCtrl;

  final _quantiteCtrl = TextEditingController();
  final _seuilCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();

  String? _forme;

  // Fréquence et heures
  int _frequence = 1;
  List<String?> _heures = [null];

  // Dates du traitement
  DateTime? _dateDebut;
  DateTime? _dateFin;

  @override
  void initState() {
    super.initState();

    _nomCtrl = TextEditingController(text: widget.initialNom ?? '');
    _dosageCtrl = TextEditingController(text: widget.initialDosage ?? '');
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _dosageCtrl.dispose();
    _quantiteCtrl.dispose();
    _seuilCtrl.dispose();
    _contactCtrl.dispose();

    super.dispose();
  }

  // ===============================
  // FORMAT DATE
  // ===============================

  String _formatDate(DateTime date) {
    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  // ===============================
  // VALIDATION / ENREGISTREMENT
  // ===============================

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final heuresSelectionnees = _heures.whereType<String>().toList();

    final Map<String, String> data = {
      'nom': _nomCtrl.text.trim(),
      'dosage': _dosageCtrl.text.trim(),
      'forme': _forme ?? '',
      'quantite': _quantiteCtrl.text.trim(),
      'seuil': _seuilCtrl.text.trim(),
      'contact': _contactCtrl.text.trim(),

      // Ancien champ : première heure
      'heure': heuresSelectionnees.isEmpty ? '' : heuresSelectionnees.first,

      // Nouveaux champs
      'frequence': _frequence.toString(),
      'heures': heuresSelectionnees.join('|'),
      'dateDebut': _dateDebut == null ? '' : _formatDate(_dateDebut!),
      'dateFin': _dateFin == null ? '' : _formatDate(_dateFin!),
    };

    MedicamentStore.instance.add(MedicamentItem.fromForm(data));

    widget.onSubmit?.call(data);

    Navigator.pop(context, data);
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label est obligatoire' : null;

  String? _number(String? v, String label) =>
      int.tryParse((v ?? '').trim()) == null
      ? '$label : entrez un nombre'
      : null;

  String? _validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Le numéro est obligatoire';
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(v.trim())) {
      return 'Le numéro doit contenir exactement 10 chiffres';
    }

    return null;
  }

  // ===============================
  // CHANGER LA FREQUENCE
  // ===============================

  void _changerFrequence(int? value) {
    if (value == null) return;

    setState(() {
      _frequence = value;

      // Adapter le nombre d'heures à la fréquence
      if (_heures.length < value) {
        _heures.addAll(List<String?>.filled(value - _heures.length, null));
      } else if (_heures.length > value) {
        _heures = _heures.take(value).toList();
      }
    });
  }

  // ===============================
  // CHOISIR UNE HEURE
  // ===============================

  Future<void> _selectHeure(int index) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final heure = picked.hour.toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');

      setState(() {
        _heures[index] = '$heure:$minute';
      });
    }
  }

  // ===============================
  // CHOISIR UNE DATE
  // ===============================

  Future<void> _selectDate(bool debut) async {
    final maintenant = DateTime.now();

    final initialDate = debut
        ? (_dateDebut ?? maintenant)
        : (_dateFin ?? _dateDebut ?? maintenant);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: debut ? DateTime(2020) : (_dateDebut ?? DateTime(2020)),
      lastDate: DateTime(2100),
      helpText: debut
          ? 'Date de début du traitement'
          : 'Date de fin du traitement',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (debut) {
          _dateDebut = picked;

          // Si la nouvelle date de début dépasse la fin,
          // on réinitialise la date de fin.
          if (_dateFin != null && _dateFin!.isBefore(picked)) {
            _dateFin = null;
          }
        } else {
          _dateFin = picked;
        }
      });
    }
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
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                senior ? 24 : 20,
                senior ? 22 : 16,
                senior ? 24 : 20,
                24,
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
                      Expanded(
                        child: Text(
                          'Ajouter un médicament',
                          style: TextStyle(
                            fontSize: senior ? 26 : 20,
                            fontWeight: FontWeight.w600,
                            color: _primary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  Padding(
                    padding: const EdgeInsets.only(left: 28, top: 4),
                    child: Text(
                      'Ajoutez un médicament à votre traitement',
                      style: TextStyle(
                        fontSize: senior ? 17 : 12,
                        color: _textSecondary,
                      ),
                    ),
                  ),

                  SizedBox(height: senior ? 26 : 20),

                  // CARTE FORMULAIRE
                  Container(
                    padding: EdgeInsets.all(senior ? 20 : 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _input(
                            controller: _nomCtrl,
                            label: 'Nom du médicament',
                            icon: Icons.medication_outlined,
                            validator: (v) => _required(v, 'Le nom'),
                            senior: senior,
                          ),

                          _input(
                            controller: _dosageCtrl,
                            label: 'Dosage',
                            icon: Icons.science_outlined,
                            validator: (v) => _required(v, 'Le dosage'),
                            senior: senior,
                          ),

                          _formeDropdown(senior),

                          _input(
                            controller: _quantiteCtrl,
                            label: 'Quantité initiale',
                            icon: Icons.inventory_2_outlined,
                            keyboard: TextInputType.number,
                            validator: (v) => _number(v, 'La quantité'),
                            senior: senior,
                          ),

                          _input(
                            controller: _seuilCtrl,
                            label: 'Seuil d\'alerte',
                            icon: Icons.notifications_none,
                            keyboard: TextInputType.number,
                            validator: (v) => _number(v, 'Le seuil'),
                            senior: senior,
                          ),

                          _input(
                            controller: _contactCtrl,
                            label: 'Contact d\'urgence',
                            icon: Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            validator: _validatePhone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            senior: senior,
                          ),

                          // FREQUENCE
                          _frequenceDropdown(senior),

                          // HEURES DYNAMIQUES
                          ...List.generate(
                            _frequence,
                            (index) => _heurePriseField(index, senior),
                          ),

                          // DATE DEBUT
                          _dateField(
                            label: 'Date de début',
                            icon: Icons.calendar_today_outlined,
                            date: _dateDebut,
                            onTap: () => _selectDate(true),
                            validator: (v) => _dateDebut == null
                                ? 'Choisissez la date de début'
                                : null,
                            senior: senior,
                          ),

                          // DATE FIN
                          _dateField(
                            label: 'Date de fin',
                            icon: Icons.event_available_outlined,
                            date: _dateFin,
                            onTap: () => _selectDate(false),
                            validator: (v) {
                              if (_dateFin == null) {
                                return 'Choisissez la date de fin';
                              }

                              if (_dateDebut != null &&
                                  _dateFin!.isBefore(_dateDebut!)) {
                                return 'La date de fin doit être après le début';
                              }

                              return null;
                            },
                            senior: senior,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: senior ? 32 : 28),

                  // BOUTON AJOUTER
                  SizedBox(
                    width: double.infinity,
                    height: senior ? 68 : 52,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(senior ? 28 : 24),
                        ),
                      ),
                      child: Text(
                        'Ajouter',
                        style: TextStyle(
                          fontSize: senior ? 22 : 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
  // FREQUENCE PAR JOUR
  // ===============================

  Widget _frequenceDropdown(bool senior) {
    return Padding(
      padding: EdgeInsets.only(bottom: senior ? 18 : 12),
      child: DropdownButtonFormField<int>(
        initialValue: _frequence,
        isExpanded: true,
        decoration: _decoration('Fréquence par jour', Icons.repeat, senior),
        items: List.generate(4, (index) {
          final nombre = index + 1;

          return DropdownMenuItem<int>(
            value: nombre,
            alignment: Alignment.center,
            child: Text(
              nombre == 1 ? '1 fois par jour' : '$nombre fois par jour',
              style: TextStyle(fontSize: senior ? 19 : 14),
            ),
          );
        }),
        onChanged: _changerFrequence,
        validator: (v) => v == null ? 'Choisissez une fréquence' : null,
      ),
    );
  }

  // ===============================
  // HEURES DE PRISE
  // ===============================

  Widget _heurePriseField(int index, bool senior) {
    return Padding(
      padding: EdgeInsets.only(bottom: senior ? 18 : 12),
      child: TextFormField(
        key: ValueKey('heure_$index'),
        readOnly: true,
        onTap: () => _selectHeure(index),
        validator: (v) => _heures[index] == null
            ? 'Choisissez l\'heure de prise ${index + 1}'
            : null,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: senior ? 19 : 14),
        decoration:
            _decoration(
              'Heure de prise ${index + 1}',
              Icons.access_time,
              senior,
            ).copyWith(
              hintText: _heures[index] ?? 'Choisir une heure',
              suffixIcon: Icon(
                Icons.schedule,
                color: _primary,
                size: senior ? 28 : 20,
              ),
            ),
      ),
    );
  }

  // ===============================
  // DATES DE TRAITEMENT
  // ===============================

  Widget _dateField({
    required String label,
    required IconData icon,
    required DateTime? date,
    required VoidCallback onTap,
    required String? Function(String?) validator,
    required bool senior,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: senior ? 18 : 12),
      child: TextFormField(
        readOnly: true,
        onTap: onTap,
        validator: validator,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: senior ? 19 : 14, color: Colors.black87),
        decoration: _decoration(label, icon, senior).copyWith(
          hintText: date == null ? label : _formatDate(date),
          suffixIcon: Icon(
            Icons.calendar_month,
            color: _primary,
            size: senior ? 28 : 20,
          ),
        ),
      ),
    );
  }

  // ===============================
  // ICONE DU CHAMP
  // ===============================

  Widget _leadingIcon(IconData icon, bool senior) {
    final size = senior ? 42.0 : 32.0;

    return Container(
      margin: const EdgeInsets.all(8),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: senior ? 25 : 18, color: _primary),
    );
  }

  // ===============================
  // STYLE DES CHAMPS
  // ===============================

  InputDecoration _decoration(String label, IconData icon, bool senior) {
    return InputDecoration(
      hintText: label,
      hintStyle: TextStyle(
        fontSize: senior ? 17 : 13,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
      prefixIcon: _leadingIcon(icon, senior),
      filled: true,
      fillColor: _field,
      contentPadding: EdgeInsets.symmetric(vertical: senior ? 21 : 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // ===============================
  // CHAMP DE SAISIE
  // ===============================

  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    required bool senior,
    TextInputType keyboard = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: senior ? 18 : 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: inputFormatters,
        validator: validator,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: senior ? 19 : 14),
        decoration: _decoration(label, icon, senior),
      ),
    );
  }

  // ===============================
  // LISTE DES FORMES
  // ===============================

  Widget _formeDropdown(bool senior) {
    return Padding(
      padding: EdgeInsets.only(bottom: senior ? 18 : 12),
      child: DropdownButtonFormField<String>(
        initialValue: _forme,
        isExpanded: true,
        alignment: Alignment.center,
        icon: Icon(
          Icons.keyboard_arrow_down,
          color: _primary,
          size: senior ? 30 : 24,
        ),
        decoration: _decoration(
          'Forme (comprimé...)',
          Icons.category_outlined,
          senior,
        ),
        items: _formes.map((f) {
          return DropdownMenuItem<String>(
            value: f,
            alignment: Alignment.center,
            child: Text(f, style: TextStyle(fontSize: senior ? 19 : 14)),
          );
        }).toList(),
        onChanged: (v) => setState(() => _forme = v),
        validator: (v) => v == null ? 'Choisissez une forme' : null,
      ),
    );
  }
}
