import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart' show AuthStore, AppUser;
import '../screens/medicaments/add_medicament_screen.dart';
import '../screens/medicaments/traitements_list_screen.dart'
    show TreatmentGroupViewData, TreatmentsListScreen;
import '../screens/history/history_screen.dart';
import '../widgets/custom_button.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.treatments = const <TreatmentGroupViewData>[],
  });

  /// Treatment groups are supplied by the existing app/Data layer.
  /// This screen does not read or modify the database.
  final List<TreatmentGroupViewData> treatments;

  static const Color backgroundColor = Color(0xFFEAF8F4);
  static const Color primaryColor = Color(0xFF168B70);
  static const Color darkGreen = Color(0xFF245B4D);

  List<TreatmentGroupViewData> _buildTreatmentGroups() {
    final medications = MedicamentStore.instance.items;
    final Map<String, List<MedicamentItem>> grouped = {};
    final Map<String, String> displayNames = {};

    for (final medication in medications) {
      final treatmentName = medication.nomTraitement.trim();
      if (treatmentName.isEmpty) continue;
      final key = treatmentName.toLowerCase();
      displayNames.putIfAbsent(key, () => treatmentName);
      grouped.putIfAbsent(key, () => <MedicamentItem>[]).add(medication);
    }

    return grouped.entries.map((entry) {
      final groupMedications = entry.value;
      final first = groupMedications.first;
      final nextDose =
          first.prochainePrise?.toString() ??
          (first.heuresPrise.isNotEmpty ? first.heuresPrise.first : null);
      return TreatmentGroupViewData(
        id: 'treatment_${entry.key}',
        name: displayNames[entry.key]!,
        medications: List<MedicamentItem>.unmodifiable(groupMedications),
        nextDoseTime: nextDose,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, isSenior, _) {
        final double scale = isSenior ? 1.4 : 1.0;

        return AnimatedBuilder(
          animation: AuthStore.instance,
          builder: (context, _) {
            final user = AuthStore.instance.currentUser;

            return Scaffold(
              backgroundColor: backgroundColor,
              appBar: AppBar(
                toolbarHeight: 56 * scale,
                backgroundColor: backgroundColor,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: primaryColor,
                    size: 20 * scale,
                  ),
                  onPressed: () => Navigator.maybePop(context),
                ),
                title: Text(
                  'profile'.tr(),
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: 18 * scale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              body: SafeArea(
                child: user == null
                    ? Center(
                        child: Text(
                          'no_user_connected'.tr(),
                          style: TextStyle(fontSize: 16 * scale),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            SizedBox(height: 10 * scale),
                            Container(
                              width: 94 * scale,
                              height: 94 * scale,
                              decoration: const BoxDecoration(
                                color: Color(0xFFD4F2E8),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.person_outline,
                                size: 58 * scale,
                                color: primaryColor,
                              ),
                            ),
                            SizedBox(height: 13 * scale),
                            Text(
                              user.nom.isEmpty ? 'your_name'.tr() : user.nom,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20 * scale,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            SizedBox(height: 5 * scale),
                            Text(
                              user.email,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12 * scale,
                                color: Colors.black54,
                              ),
                            ),
                            SizedBox(height: 25 * scale),
                            Container(
                              margin: EdgeInsets.symmetric(
                                horizontal: isSenior ? 14 : 25,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16 * scale,
                                vertical: 8 * scale,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20 * scale),
                              ),
                              child: Column(
                                children: [
                                  _profileItem(
                                    icon: Icons.person,
                                    title: 'edit_profile'.tr(),
                                    senior: isSenior,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditProfileScreen(user: user),
                                      ),
                                    ),
                                  ),
                                  _sectionDivider(),
                                  _profileItem(
                                    icon: Icons.phone,
                                    title: 'emergency_contact'.tr(),
                                    senior: isSenior,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EmergencyContactScreen(user: user),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 2 * scale,
                                    ),
                                    child: Divider(
                                      height: 1,
                                      thickness: 1.2 * scale,
                                      color: const Color(0xFF9EAAA5),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _showLanguageDialog(context),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12 * scale,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '${'language'.tr()} : ',
                                            style: TextStyle(
                                              fontSize: 12 * scale,
                                            ),
                                          ),
                                          Text(
                                            _languageName(context.locale),
                                            style: TextStyle(
                                              fontSize: 12 * scale,
                                            ),
                                          ),
                                          SizedBox(width: 5 * scale),
                                          Icon(
                                            Icons.keyboard_arrow_down,
                                            size: 18 * scale,
                                            color: primaryColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _sectionDivider(),
                                  TextButton(
                                    onPressed: () => _showLogoutDialog(context),
                                    child: Text(
                                      'logout'.tr(),
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 13 * scale,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 20 * scale),
                          ],
                        ),
                      ),
              ),
              bottomNavigationBar: _bottomNav(context, isSenior),
            );
          },
        );
      },
    );
  }

  static String _languageName(Locale locale) {
    switch (locale.languageCode) {
      case 'ar':
        return 'العربية';
      case 'en':
        return 'English';
      default:
        return 'Français';
    }
  }

  static Widget _profileItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool senior = false,
  }) {
    final double scale = senior ? 1.4 : 1.0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 11 * scale),
        child: Row(
          children: [
            SizedBox(width: 2 * scale),
            Icon(icon, color: primaryColor, size: 19 * scale),
            SizedBox(width: 14 * scale),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 12 * scale, color: Colors.black),
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey, size: 19 * scale),
          ],
        ),
      ),
    );
  }

  static Widget _sectionDivider() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 2),
    child: Divider(height: 1, thickness: 1, color: Color(0xFFB8C5C0)),
  );

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('choose_language'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _languageItem(
              context,
              dialogContext,
              'Français',
              const Locale('fr'),
            ),
            _languageItem(
              context,
              dialogContext,
              'العربية',
              const Locale('ar'),
            ),
            _languageItem(
              context,
              dialogContext,
              'English',
              const Locale('en'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _languageItem(
    BuildContext context,
    BuildContext dialogContext,
    String language,
    Locale locale,
  ) {
    final selected = context.locale.languageCode == locale.languageCode;

    return ListTile(
      title: Text(language),
      trailing: selected ? const Icon(Icons.check, color: primaryColor) : null,
      onTap: () async {
        await context.setLocale(locale);
        if (dialogContext.mounted) Navigator.pop(dialogContext);
      },
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('logout'.tr()),
        content: Text('logout_confirmation'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () async {
              await AuthStore.instance.logout();
              try {
                await MedicamentStore.instance.load(force: true);
                await PriseStore.instance.load(force: true);
              } catch (_) {}

              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'logout'.tr(),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomNav(BuildContext context, bool senior) {
    final double scale = senior ? 1.4 : 1.0;

    return Container(
      margin: EdgeInsets.fromLTRB(10, 0, 10, 8 * scale),
      height: 38 * scale,
      padding: EdgeInsets.symmetric(horizontal: 3 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12 * scale),
      ),
      child: Row(
        children: [
          _navItem(context, Icons.home_outlined, 'home'.tr(), 0, senior),
          _navItem(
            context,
            Icons.medication_outlined,
            'medication'.tr(),
            1,
            senior,
          ),
          _navItem(
            context,
            Icons.calendar_month_outlined,
            'history'.tr(),
            2,
            senior,
          ),
          _navItem(context, Icons.person_outline, 'profile'.tr(), 3, senior),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    IconData icon,
    String label,
    int index,
    bool senior,
  ) {
    final selected = index == 3;
    final double scale = senior ? 1.4 : 1.0;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (selected) return;

          Navigator.of(context).popUntil((route) => route.isFirst);

          switch (index) {
            case 0:
              break;
            case 1:
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TreatmentsListScreen(treatments: _buildTreatmentGroups()),
                ),
              );
              break;
            case 2:
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => HistoriqueScreen()));
              break;
          }
        },
        borderRadius: BorderRadius.circular(10 * scale),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14 * scale,
              color: selected
                  ? const Color(0xFF1F7A52)
                  : const Color(0xFF8C9691),
            ),
            SizedBox(height: 1 * scale),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7.5 * scale,
                color: selected
                    ? const Color(0xFF1F7A52)
                    : const Color(0xFF8C9691),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            SizedBox(height: 2 * scale),
            Container(
              width: 20 * scale,
              height: 2 * scale,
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
}

class EditProfileScreen extends StatefulWidget {
  final AppUser user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController nameController;
  late final TextEditingController emailController;
  late final TextEditingController phoneController;
  late final TextEditingController emergencyNameController;
  late final TextEditingController emergencyPhoneController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.user.nom);
    emailController = TextEditingController(text: widget.user.email);
    phoneController = TextEditingController(text: widget.user.telephone);
    emergencyNameController = TextEditingController(
      text: widget.user.contactNom,
    );
    emergencyPhoneController = TextEditingController(
      text: widget.user.contactTel,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    emergencyNameController.dispose();
    emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty) {
      _message('profile_fill_name_email'.tr());
      return;
    }

    final error = await AuthStore.instance.updateCurrentUser(
      nom: nameController.text,
      email: emailController.text,
      telephone: phoneController.text.trim(),
      contactNom: emergencyNameController.text.trim(),
      contactTel: emergencyPhoneController.text.trim(),
    );

    if (!mounted) return;
    if (error != null) {
      _message(
        error == 'email_exists'
            ? 'profile_email_exists'.tr()
            : 'profile_update_error'.tr(),
      );
      return;
    }
    Navigator.pop(context);
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) => _EditFormScaffold(
    title: 'edit_profile'.tr(),
    children: [
      _editField('full_name'.tr(), nameController, Icons.person),
      _editField(
        'email_address'.tr(),
        emailController,
        Icons.email_outlined,
        keyboard: TextInputType.emailAddress,
      ),
      _editField(
        'phone'.tr(),
        phoneController,
        Icons.phone_outlined,
        keyboard: TextInputType.phone,
      ),
      _editField(
        'emergency_contact_name'.tr(),
        emergencyNameController,
        Icons.person_outline,
      ),
      _editField(
        'emergency_phone_number'.tr(),
        emergencyPhoneController,
        Icons.phone_in_talk_outlined,
        keyboard: TextInputType.phone,
      ),
      _saveButton(_save),
    ],
  );
}

class EmergencyContactScreen extends StatefulWidget {
  final AppUser user;

  const EmergencyContactScreen({super.key, required this.user});

  @override
  State<EmergencyContactScreen> createState() => _EmergencyContactScreenState();
}

class _EmergencyContactScreenState extends State<EmergencyContactScreen> {
  late final TextEditingController contactNameController;
  late final TextEditingController contactPhoneController;

  @override
  void initState() {
    super.initState();
    contactNameController = TextEditingController(text: widget.user.contactNom);
    contactPhoneController = TextEditingController(
      text: widget.user.contactTel,
    );
  }

  @override
  void dispose() {
    contactNameController.dispose();
    contactPhoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (contactPhoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('enter_emergency_number'.tr())));
      return;
    }

    await AuthStore.instance.updateCurrentUser(
      contactNom: contactNameController.text.trim(),
      contactTel: contactPhoneController.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => _EditFormScaffold(
    title: 'emergency_contact'.tr(),
    children: [
      _editField(
        'contact_name'.tr(),
        contactNameController,
        Icons.person_outline,
      ),
      _editField(
        'emergency_number'.tr(),
        contactPhoneController,
        Icons.phone,
        keyboard: TextInputType.phone,
      ),
      _saveButton(_save),
    ],
  );
}

class _EditFormScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _EditFormScaffold({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        final double scale = senior ? 1.4 : 1.0;

        return Scaffold(
          backgroundColor: ProfileScreen.backgroundColor,
          appBar: AppBar(
            toolbarHeight: 56 * scale,
            backgroundColor: ProfileScreen.backgroundColor,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: ProfileScreen.primaryColor,
                size: 24 * scale,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: ProfileScreen.darkGreen,
                fontSize: 18 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                22 * scale,
                20 * scale,
                22 * scale,
                30 * scale,
              ),
              child: Container(
                padding: EdgeInsets.all(18 * scale),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20 * scale),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Widget _editField(
  String label,
  TextEditingController controller,
  IconData icon, {
  TextInputType keyboard = TextInputType.text,
}) {
  return ValueListenableBuilder<bool>(
    valueListenable: SeniorModeController.isSenior,
    builder: (context, senior, _) {
      final double scale = senior ? 1.4 : 1.0;

      return Padding(
        padding: EdgeInsets.only(bottom: 16 * scale),
        child: TextField(
          controller: controller,
          keyboardType: keyboard,
          style: TextStyle(fontSize: 14 * scale),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(fontSize: 14 * scale),
            prefixIcon: Icon(
              icon,
              color: ProfileScreen.primaryColor,
              size: 22 * scale,
            ),
            contentPadding: EdgeInsets.symmetric(
              vertical: 16 * scale,
              horizontal: 12 * scale,
            ),
            filled: true,
            fillColor: const Color(0xFFF3F7F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13 * scale),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      );
    },
  );
}

Widget _saveButton(VoidCallback onPressed) {
  return ValueListenableBuilder<bool>(
    valueListenable: SeniorModeController.isSenior,
    builder: (context, senior, _) {
      final double scale = senior ? 1.4 : 1.0;

      return SizedBox(
        height: 46 * scale,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: ProfileScreen.primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25 * scale),
            ),
          ),
          child: Text(
            'save'.tr(),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14 * scale),
          ),
        ),
      );
    },
  );
}
