import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../widgets/custom_button.dart' show SeniorModeController;

const Color _green = Color(0xFF16856B);
const Color _darkGreen = Color(0xFF12634F);
const Color _background = Color(0xFFF1F8F5);
const Color _textColor = Color(0xFF263C36);

class RapportPdfScreen extends StatelessWidget {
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

  void _showMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('report_feature_not_available'.tr()),
        backgroundColor: _darkGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              onPressed: onBack ?? () => Navigator.pop(context),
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
                          color: _green.withOpacity(0.08),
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
                            color: _green.withOpacity(0.10),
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
                          '-- %',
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
                            color: _background.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12 * scale),
                          ),
                          child: Icon(
                            Icons.bar_chart_rounded,
                            color: _green,
                            size: 45 * scale,
                          ),
                        ),

                        SizedBox(height: 24 * scale),

                        _MedicineTable(scale: scale),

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
                            onPressed:
                                onDownload ?? () => _showMessage(context),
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
                            onPressed: onShare ?? () => _showMessage(context),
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
                        onTap: () => onNavigate?.call(0),
                      ),

                      _NavigationItem(
                        icon: Icons.medication_outlined,
                        label: 'report_nav_medicines'.tr(),
                        scale: scale,
                        onTap: () => onNavigate?.call(1),
                      ),

                      _NavigationItem(
                        icon: Icons.insert_drive_file_outlined,
                        label: 'report_nav_report'.tr(),
                        scale: scale,
                        selected: true,
                        onTap: () => onNavigate?.call(2),
                      ),

                      _NavigationItem(
                        icon: Icons.person_outline,
                        label: 'report_nav_profile'.tr(),
                        scale: scale,
                        onTap: () => onNavigate?.call(3),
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

  const _MedicineTable({required this.scale});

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
