import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:meditrack/presentation/scanner/scanner_screen.dart';
import 'package:meditrack/services/ocr_service.dart';

      
class ScannerCameraPage extends StatefulWidget {
  const ScannerCameraPage({super.key});

  @override
  State<ScannerCameraPage> createState() => _ScannerCameraPageState();
}

class _ScannerCameraPageState extends State<ScannerCameraPage> {
  CameraController? _controller;
  String? _erreur;
  bool _analyse = false;
  final OcrService _ocr = OcrService();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _erreur = 'Aucune caméra trouvée.');
        return;
      }

      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      //Android demande ici la permission camera à l'utilisateur.
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException catch (e) {
      debugPrint('Erreur caméra: ${e.code} ${e.description}');
      if (!mounted) return;
      setState(() {
        _erreur = e.code == 'CameraAccessDenied'
            ? "Permission caméra refusée. Autorisez l'appareil photo dans "
                'Paramètres > Applications > MediTrack > Autorisations.'
            : 'Caméra indisponible (${e.code}).';
      });
    } catch (e) {
      debugPrint('Erreur caméra: $e');
      if (!mounted) return;
      setState(() => _erreur = 'Caméra indisponible.');
    }
  }
  

  Future<void> _capturer() async {
    final controller = _controller;
    if (controller == null || _analyse) return;

    setState(() => _analyse = true);
    try {
      final photo = await controller.takePicture();
      final resultat = await _ocr.scanOrdonnance(photo.path);
      debugPrint('OCR résultat: $resultat');

      if (!mounted) return;

      final nom = resultat?['nom'] ?? '';
      final dosage = resultat?['dosage'] ?? '';

      final choix = await Navigator.push<dynamic>(
        context,
        MaterialPageRoute(
          builder: (_) => ScannerScreen(
            initialNom: nom,
            initialDosage: dosage,
            cameraPreview: Image.file(File(photo.path), fit: BoxFit.cover),
          ),
        ),
      );

      if (!mounted) return;
      if (choix is Map) {
        Navigator.pop(context, Map<String, String>.from(choix));
      }
    } catch (e) {
      debugPrint('Erreur capture: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lire la photo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _analyse = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _ocr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_erreur != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _erreur!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              )
            else if (controller == null || !controller.value.isInitialized)
              const Center(child: CircularProgressIndicator())
            else
              Center(child: CameraPreview(controller)),

            // Retour
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),

            // Bouton photo
            if (_erreur == null)
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Center(
                  child: _analyse
                      ? const CircularProgressIndicator()
                      : GestureDetector(
                          onTap: _capturer,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: Colors.white54,
                                width: 6,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}