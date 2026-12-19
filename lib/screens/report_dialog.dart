import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import '../data/inventory.dart';
import '../data/product.dart';
import '../data/report.dart';
import '../ui.dart';

/// Choix de la date et des options avant de créer l'inventaire PDF.
class ReportDialog extends StatefulWidget {
  const ReportDialog(this.data, {super.key});
  final Inventory data;
  @override
  State<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<ReportDialog> {
  DateTime date = DateUtils.dateOnly(DateTime.now());
  bool withEmpty = true, busy = false;
  String? error;
  Inventory get data => widget.data;
  String get fileName =>
      'inventaire-${date.toIso8601String().substring(0, 10)}.pdf';

  Future<Uint8List> create() async => compute(inventoryPdf, (
    products: data.products.values.toList(),
    shop: data.shop,
    date: date,
    withEmpty: withEmpty,
    regular: await rootBundle.load('assets/Inter-Regular.ttf'),
    bold: await rootBundle.load('assets/Inter-Bold.ttf'),
  ));

  Future<void> run(Future<bool> Function(Uint8List) action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final done = await action(await create());
      if (!mounted) return;
      if (done) return Navigator.pop(context, true);
      setState(() => busy = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = 'PDF non créé. Vérifie le stockage disponible.';
      });
    }
  }

  Future<bool> save(Uint8List bytes) async {
    final path = await FilePicker.platform.saveFile(
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );
    return kIsWeb || path != null;
  }

  Future<void> pickDate() async {
    final next = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (next != null && mounted) setState(() => date = next);
  }

  Future<void> editShop() async {
    await showDialog<void>(context: context, builder: (_) => ShopDialog(data));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = data.summary;
    return PopScope(
      canPop: !busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: IgnorePointer(
              ignoring: busy,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PanelTitle('Inventaire PDF'),
                  const SizedBox(height: 8),
                  Text(
                    '${number(s.count)} référence${s.count > 1 ? 's' : ''} pour ${money(s.cost)} HT, au prix d’achat.',
                    style: txt(14, normal, muted),
                  ),
                  if (s.unpriced > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Prix d’achat à zéro sur ${s.unpriced} référence${s.unpriced > 1 ? 's' : ''}.',
                      style: txt(14, medium, orange),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Arrêté au', style: txt(15, medium)),
                    trailing: OutlinedButton(
                      onPressed: pickDate,
                      child: Text(frenchDate(date)),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: withEmpty,
                    onChanged: (v) => setState(() => withEmpty = v),
                    title: Text(
                      'Inclure les produits en rupture',
                      style: txt(15, medium),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      data.shop.name.isEmpty
                          ? 'Nom du commerce à renseigner'
                          : data.shop.name,
                      style: txt(15, medium),
                    ),
                    subtitle: Text(
                      'Affiché en haut du document',
                      style: txt(13, normal, muted),
                    ),
                    trailing: OutlinedButton(
                      onPressed: editShop,
                      child: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(error!, style: txt(14, medium, red)),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: busy ? null : () => run(save),
                        icon: const Icon(LucideIcons.download, size: 18),
                        label: Text(
                          busy ? 'Création en cours…' : 'Enregistrer le PDF',
                        ),
                      ),
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => run(
                                (bytes) => Printing.layoutPdf(
                                  name: fileName,
                                  onLayout: (_) => bytes,
                                ),
                              ),
                        child: const Text('Aperçu et impression'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShopDialog extends StatefulWidget {
  const ShopDialog(this.data, {super.key});
  final Inventory data;
  @override
  State<ShopDialog> createState() => _ShopDialogState();
}

class _ShopDialogState extends State<ShopDialog> {
  late final name = TextEditingController(text: widget.data.shop.name);
  late final address = TextEditingController(text: widget.data.shop.address);
  late final siret = TextEditingController(text: widget.data.shop.siret);
  String? error;

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    siret.dispose();
    super.dispose();
  }

  Future<void> save() async {
    try {
      await widget.data.setShop((
        name: name.text.trim(),
        address: address.text.trim(),
        siret: siret.text.trim(),
      ));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => error = 'Enregistrement impossible.');
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PanelTitle('Mon commerce'),
            const SizedBox(height: 14),
            for (final (field, label) in [
              (name, 'Nom du commerce'),
              (address, 'Adresse'),
              (siret, 'SIRET (facultatif)'),
            ]) ...[
              TextField(
                controller: field,
                style: txt(15),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: label),
              ),
              const SizedBox(height: 14),
            ],
            if (error != null) Text(error!, style: txt(14, medium, red)),
            FilledButton(onPressed: save, child: const Text('Enregistrer')),
          ],
        ),
      ),
    ),
  );
}
