import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../widgets/custom_button.dart' show SeniorModeController;

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    this.cameraPreview,
    this.initialNom = '',
    this.initialDosage = '',
  });

  // Camera Preview fourni par Membre 4
  final Widget? cameraPreview;

  // Informations reçues depuis le service OCR
  final String initialNom;
  final String initialDosage;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  static const Color green = Color(0xFF16856B);
  static const Color darkGreen = Color(0xFF12634F);
  static const Color background = Color(0xFFEAF5F1);
  static const Color softGreen = Color(0xFFC9EBDD);

  late TextEditingController nomController;
  late TextEditingController dosageController;

  bool modifier = false;

  @override
  void initState() {
    super.initState();

    nomController = TextEditingController(text: widget.initialNom);
    dosageController = TextEditingController(text: widget.initialDosage);
  }

  @override
  void dispose() {
    nomController.dispose();
    dosageController.dispose();
    super.dispose();
  }

  // Confirmer les informations
  void _confirmer() {
    if (nomController.text.trim().isEmpty ||
        dosageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('scanner_no_information'.tr())));
      return;
    }

    Navigator.pop(context, {
      'nom': nomController.text.trim(),
      'dosage': dosageController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, isSenior, child) {
        // Facteur d'agrandissement
        final double scale = isSenior ? 1.2 : 1.0;

        return Scaffold(
          backgroundColor: background,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: 16 * scale,
                vertical: 12 * scale,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.chevron_left,
                          color: darkGreen,
                          size: 30 * scale,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'scanner_title'.tr(),
                          style: TextStyle(
                            fontSize: 19 * scale,
                            fontWeight: FontWeight.w600,
                            color: darkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 12 * scale),

                  // ZONE SCANNER / CAMERA
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18 * scale),
                    child: Container(
                      height: 300 * scale,
                      width: double.infinity,
                      color: Colors.black12,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Camera Preview de Membre 4
                          widget.cameraPreview ??
                              Container(
                                color: const Color(0xFF263C36),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.camera_alt_outlined,
                                      color: Colors.white,
                                      size: 55 * scale,
                                    ),
                                    SizedBox(height: 12 * scale),
                                    Text(
                                      'scanner_camera_unavailable'.tr(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14 * scale,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                          // CADRE DE DETECTION
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.all(35 * scale),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2 * scale,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    5 * scale,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // INSTRUCTION
                          Positioned(
                            bottom: 15 * scale,
                            left: 5,
                            right: 5,
                            child: Text(
                              'scanner_instruction'.tr(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12 * scale,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 16 * scale),

                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18 * scale),
                    decoration: BoxDecoration(
                      color: softGreen,
                      borderRadius: BorderRadius.circular(18 * scale),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'scanner_detected_info'.tr(),
                          style: TextStyle(
                            fontSize: 15 * scale,
                            fontWeight: FontWeight.bold,
                            color: darkGreen,
                          ),
                        ),

                        SizedBox(height: 14 * scale),

                        // NOM DU MEDICAMENT
                        Text(
                          'scanner_medicine_name'.tr(),
                          style: TextStyle(
                            fontSize: 12 * scale,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        SizedBox(height: 5 * scale),

                        TextField(
                          controller: nomController,
                          readOnly: !modifier,
                          style: TextStyle(fontSize: 14 * scale),
                          decoration: InputDecoration(
                            hintText: 'scanner_waiting_detection'.tr(),
                            hintStyle: TextStyle(fontSize: 13 * scale),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12 * scale,
                              vertical: 10 * scale,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10 * scale),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        SizedBox(height: 10 * scale),

                        // DOSAGE
                        Text(
                          'scanner_dosage'.tr(),
                          style: TextStyle(
                            fontSize: 12 * scale,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        SizedBox(height: 5 * scale),

                        TextField(
                          controller: dosageController,
                          readOnly: !modifier,
                          style: TextStyle(fontSize: 14 * scale),
                          decoration: InputDecoration(
                            hintText: 'scanner_waiting_detection'.tr(),
                            hintStyle: TextStyle(fontSize: 13 * scale),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12 * scale,
                              vertical: 10 * scale,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10 * scale),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        SizedBox(height: 18 * scale),

                        // BOUTONS
                        Row(
                          children: [
                            // MODIFIER
                            Expanded(
                              child: SizedBox(
                                height: 48 * scale,
                                child: OutlinedButton(
                                  onPressed: () {
                                    setState(() {
                                      modifier = !modifier;
                                    });
                                  },
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: darkGreen,
                                    side: BorderSide(
                                      color: green,
                                      width: 1.5 * scale,
                                    ),
                                    shape: const StadiumBorder(),
                                    padding: EdgeInsets.symmetric(
                                      vertical: 12 * scale,
                                    ),
                                  ),
                                  child: Text(
                                    modifier
                                        ? 'scanner_finish'.tr()
                                        : 'scanner_edit'.tr(),
                                    style: TextStyle(
                                      fontSize: 14 * scale,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(width: 12 * scale),

                            // CONFIRMER
                            Expanded(
                              child: SizedBox(
                                height: 48 * scale,
                                child: ElevatedButton(
                                  onPressed: _confirmer,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: darkGreen,
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                    padding: EdgeInsets.symmetric(
                                      vertical: 12 * scale,
                                    ),
                                  ),
                                  child: Text(
                                    'scanner_confirm'.tr(),
                                    style: TextStyle(
                                      fontSize: 14 * scale,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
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
            ),
          ),
        );
      },
    );
  }
}
