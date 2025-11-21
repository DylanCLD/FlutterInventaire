import 'package:flutter/material.dart';

/// Bouton flottant "+" qui ouvre un bottom sheet avec 3 choix.
/// On peut brancher des callbacks depuis le parent.
/// Si un callback est null, on affiche un SnackBar par défaut.
class AddProductButton extends StatelessWidget {
  const AddProductButton({
    super.key,
    this.onScanBarcode,
    this.onScanVisual,
    this.onAddManual,
  });

  final VoidCallback? onScanBarcode;
  final VoidCallback? onScanVisual;
  final VoidCallback? onAddManual;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      child: const Icon(Icons.add),
      onPressed: () => _openMenu(context),
    );
  }

  void _openMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // 📌 NOUVEAU : Ajouter via code-barres
              ListTile(
                leading: const Icon(Icons.qr_code_scanner),
                title: const Text('Ajouter via code-barres'),
                onTap: () => _callOrFallback(
                  sheetCtx,
                  onScanBarcode,
                  "Scan code-barres non disponible.",
                ),
              ),

              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Scan visuel (photo)'),
                onTap: () => _callOrFallback(
                  sheetCtx,
                  onScanVisual,
                  "Scan visuel non disponible.",
                ),
              ),

              ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('Ajout manuel'),
                onTap: () => _callOrFallback(
                  sheetCtx,
                  onAddManual,
                  "Ajout manuel non disponible.",
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _callOrFallback(
    BuildContext sheetCtx,
    VoidCallback? cb,
    String fallbackMsg,
  ) {
    Navigator.of(sheetCtx).pop(); // ferme le bottom sheet

    if (cb != null) {
      cb();
    } else {
      ScaffoldMessenger.of(sheetCtx).showSnackBar(
        SnackBar(content: Text(fallbackMsg)),
      );
    }
  }
}
