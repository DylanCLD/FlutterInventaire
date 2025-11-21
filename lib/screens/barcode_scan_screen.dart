import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Écran plein qui ouvre la caméra et renvoie le code-barres scanné.
/// On pop() avec un String si un code est détecté.
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  bool _isDone = false; // pour éviter plusieurs pops

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scanner un code-barres"),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          )
        ],
      ),
      body: Stack(
        children: [
          // Caméra + détection
          MobileScanner(
            onDetect: (capture) {
              if (_isDone) return;
              if (capture.barcodes.isEmpty) return;

              final barcode = capture.barcodes.first;
              final value = barcode.rawValue;

              if (value == null || value.isEmpty) return;

              _isDone = true;
              Navigator.pop(context, value); // on renvoie la valeur scannée
            },
          ),

          // Petit overlay au milieu pour viser
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.9),
                  width: 2,
                ),
                color: Colors.black.withOpacity(0.1),
              ),
            ),
          ),

          // Texte d'aide
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Place le code-barres dans le cadre",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
