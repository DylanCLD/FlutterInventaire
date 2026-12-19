import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../ui.dart';

class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key, this.last = ''});

  /// Code lu juste avant : ignoré tant que l'article reste devant la caméra.
  final String last;
  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  final manual = TextEditingController();
  bool done = false;
  DateTime lastSeen = DateTime.now();
  bool useCamera = true;
  @override
  void dispose() {
    manual.dispose();
    super.dispose();
  }

  void detected(String? raw) {
    if (widget.last.isNotEmpty && raw?.trim() == widget.last) {
      final now = DateTime.now();
      final stillThere = now.difference(lastSeen).inMilliseconds < 2500;
      lastSeen = now;
      if (stillThere) return;
    }
    finish(raw);
  }

  void finish(String? raw) {
    final code = raw?.trim() ?? '';
    if (done ||
        code.isEmpty ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    done = true;
    SystemSound.play(SystemSoundType.click);
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scanner un code-barres')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (useCamera &&
                    MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                  Expanded(
                    child: ClipRRect(
                      borderRadius: radius(16),
                      child: Container(
                        width: double.infinity,
                        color: ink,
                        child: MobileScanner(
                          onDetect: (capture) {
                            if (capture.barcodes.isNotEmpty) {
                              detected(capture.barcodes.first.rawValue);
                            }
                          },
                          errorBuilder: (ctx, err) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                'Caméra indisponible. Saisis le code ci-dessous.',
                                style: txt(16, medium, white),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          overlayBuilder: (ctx, b) => Center(
                            child: FractionallySizedBox(
                              widthFactor: .78,
                              heightFactor: .4,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: radius(16),
                                  border: Border.all(width: 2, color: white),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Row(
                  // Garde le focus du champ quand la caméra disparaît.
                  key: const ValueKey('saisie'),
                  children: [
                    Expanded(
                      child: TextField(
                        controller: manual,
                        onSubmitted: finish,
                        onTap: () => setState(() => useCamera = false),
                        decoration: const InputDecoration(
                          labelText: 'Code-barres',
                          prefixIcon: Icon(LucideIcons.barcode),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => finish(manual.text),
                      child: const Text('Valider'),
                    ),
                  ],
                ),
                if (!useCamera)
                  TextButton(
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() => useCamera = true);
                    },
                    child: const Text('Réactiver la caméra'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
