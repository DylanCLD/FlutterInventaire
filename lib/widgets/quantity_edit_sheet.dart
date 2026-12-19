import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/product.dart';
import '../ui.dart';

class QuantityEditSheet extends StatefulWidget {
  const QuantityEditSheet({
    super.key,
    required this.initial,
    required this.title,
    this.threshold = false,
  });
  final int initial;
  final String title;
  final bool threshold;
  @override
  State<QuantityEditSheet> createState() => _QuantityEditSheetState();
}

class _QuantityEditSheetState extends State<QuantityEditSheet> {
  late final ctrl = TextEditingController(text: '${widget.initial}');
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void save() {
    final n = int.tryParse(ctrl.text);
    if (n != null) Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PanelTitle(
              widget.threshold ? 'Seuil d’alerte' : 'Modifier la quantité',
            ),
            Text(
              widget.title,
              style: txt(15, medium, muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: txt(28, bold),
              textAlign: TextAlign.center,
              onSubmitted: (_) => save(),
              onTap: () => ctrl.selection = TextSelection(
                baseOffset: 0,
                extentOffset: ctrl.text.length,
              ),
              decoration: InputDecoration(
                labelText: widget.threshold ? 'Seuil' : 'Quantité',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final delta in [-10, -1, 1, 10])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () =>
                            ctrl.text = ((int.tryParse(ctrl.text) ?? 0) + delta)
                                .clamp(0, maxQuantity)
                                .toString(),
                        child: Text('${delta > 0 ? '+' : ''}$delta'),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ValueListenableBuilder(
                valueListenable: ctrl,
                builder: (ctx, v, _) => FilledButton(
                  onPressed: v.text.isEmpty ? null : save,
                  child: const Text('Enregistrer'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
