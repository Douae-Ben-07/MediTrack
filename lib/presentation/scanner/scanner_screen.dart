import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../services/ocr_service.dart';
import '../widgets/custom_button.dart' show SeniorModeController;

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    this.cameraPreview,
    this.initialNom = '',
    this.initialDosage = '',
  });

  final Widget? cameraPreview;
  final String initialNom;
  final String initialDosage;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  static const Color green = Color(0xFF16856B);
  static const Color darkGreen = Color(0xFF12634F);
  static const Color background = Color(0xFFEAF5F1);
  static const Color softGreen = Color(0xFFC9EBDD);

  late final TextEditingController nomController;
  late final TextEditingController dosageController;

  CameraController? _cameraController;
  final OcrService _ocrService = OcrService();

  bool modifier = false;
  bool _isInitializing = true;
  bool _isScanning = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    nomController = TextEditingController(text: widget.initialNom);
    dosageController = TextEditingController(text: widget.initialDosage);
    if (widget.cameraPreview == null) {
      _initCamera();
    } else {
      _isInitializing = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.cameraPreview != null) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _cameraController?.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed && !_isScanning) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    if (!mounted) return;
    setState(() {
      _isInitializing = true;
      _permissionDenied = false;
    });

    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _permissionDenied = true;
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() => _isInitializing = false);
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final prev = _cameraController;
      _cameraController = null;
      await prev?.dispose();

      final ctrl = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await ctrl.initialize();

      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _cameraController = ctrl;
        _isInitializing = false;
      });
    } catch (e) {
      debugPrint('[MediTrack] Erreur caméra OCR: $e');
      if (!mounted) return;
      setState(() => _isInitializing = false);
    }
  }

  Future<void> _scannerPhoto() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized || _isScanning) return;

    setState(() => _isScanning = true);
    try {
      final photo = await ctrl.takePicture();
      final res = await _ocrService.scanOrdonnance(photo.path);
      if (!mounted) return;

      if (res == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('scanner_no_information'.tr())),
        );
        return;
      }

      setState(() {
        final nom = (res['nom'] ?? '').trim();
        final dosage = (res['dosage'] ?? '').trim();
        if (nom.isNotEmpty) nomController.text = nom;
        if (dosage.isNotEmpty) dosageController.text = dosage;
        if (nom.isEmpty || dosage.isEmpty) modifier = true;
      });
    } catch (e) {
      debugPrint('[MediTrack] Erreur scan OCR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('scanner_no_information'.tr())),
      );
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _ocrService.dispose();
    nomController.dispose();
    dosageController.dispose();
    super.dispose();
  }

  void _confirmer() {
    if (nomController.text.trim().isEmpty ||
        dosageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('scanner_no_information'.tr())),
      );
      return;
    }

    Navigator.pop(context, {
      'nom': nomController.text.trim(),
      'dosage': dosageController.text.trim(),
    });
  }

  Widget _buildCamera(double scale) {
    if (widget.cameraPreview != null) return widget.cameraPreview!;
    if (_isInitializing) {
      return Container(
        color: const Color(0xFF263C36),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }
    final ctrl = _cameraController;
    if (ctrl != null && ctrl.value.isInitialized) {
      return CameraPreview(ctrl);
    }
    return Container(
      color: const Color(0xFF263C36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt_outlined, color: Colors.white, size: 55 * scale),
          SizedBox(height: 12 * scale),
          Text(
            'scanner_camera_unavailable'.tr(),
            style: TextStyle(color: Colors.white, fontSize: 14 * scale),
          ),
          TextButton(
            onPressed: _permissionDenied ? openAppSettings : _initCamera,
            child: Text(
              _permissionDenied ? 'Paramètres' : 'Réessayer',
              style: TextStyle(color: softGreen, fontSize: 13 * scale),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, isSenior, child) {
        final double scale = isSenior ? 1.2 : 1.0;
        final canScan = widget.cameraPreview == null &&
            _cameraController != null &&
            _cameraController!.value.isInitialized &&
            !_isScanning;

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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18 * scale),
                    child: SizedBox(
                      height: 300 * scale,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildCamera(scale),
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.all(35 * scale),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2 * scale,
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(5 * scale),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 12 * scale,
                            left: 8 * scale,
                            right: 8 * scale,
                            child: Column(
                              children: [
                                if (widget.cameraPreview == null)
                                  ElevatedButton.icon(
                                    onPressed: canScan ? _scannerPhoto : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: darkGreen,
                                      foregroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                    ),
                                    icon: _isScanning
                                        ? SizedBox(
                                            width: 16 * scale,
                                            height: 16 * scale,
                                            child:
                                                const CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.document_scanner),
                                    label: Text(
                                      _isScanning ? '...' : 'Scanner',
                                      style: TextStyle(fontSize: 13 * scale),
                                    ),
                                  ),
                                SizedBox(height: 6 * scale),
                                Text(
                                  'scanner_instruction'.tr(),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12 * scale,
                                  ),
                                ),
                              ],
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
                              borderRadius:
                                  BorderRadius.circular(10 * scale),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        SizedBox(height: 10 * scale),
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
                              borderRadius:
                                  BorderRadius.circular(10 * scale),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        SizedBox(height: 18 * scale),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48 * scale,
                                child: OutlinedButton(
                                  onPressed: () =>
                                      setState(() => modifier = !modifier),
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