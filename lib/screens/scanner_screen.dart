import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends StatelessWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Busca el QR 👀")),
      body: MobileScanner(
        // Controller para manejar la cámara (opcional, por defecto funciona bien)
        controller: MobileScannerController(
          detectionSpeed: DetectionSpeed.noDuplicates,
          facing: CameraFacing.back,
        ),
        onDetect: (capture) {
          final List<Barcode> barcodes = capture.barcodes;

          if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
            final String code = barcodes.first.rawValue!;
            debugPrint('Código detectado: $code');

            // Cerramos la pantalla y devolvemos el código encontrado
            Navigator.pop(context, code);
          }
        },
      ),
    );
  }
}
