import 'package:flutter/material.dart';
import '../data/catalogue.dart';
import '../data/product.dart';
import '../ui.dart';
import 'pack.dart';
import 'recall_notice.dart';

enum ActionItem { quantity, edit, archive, delete }

class ProductDetailSheet extends StatelessWidget {
  const ProductDetailSheet(this.p, this.threshold, {super.key});
  final Product p;
  final int threshold;
  @override
  Widget build(BuildContext context) {
    void choose(ActionItem action) => Navigator.pop(context, action);
    Widget info(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label, style: txt(14, FontWeight.w500, muted))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: txt(14, medium),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PackIcon(p.pack, size: 62),
                  const SizedBox(width: 15),
                  Expanded(child: PanelTitle(p.name)),
                ],
              ),
              const SizedBox(height: 16),
              StatusBadge(p.archived ? null : p.status(threshold)),
              const SizedBox(height: 12),
              if (catalogue.recall(p.code) case final recall?) ...[
                RecallNotice(recall),
                const SizedBox(height: 8),
              ],
              if (p.brand.isNotEmpty) info('Marque', p.brand),
              info('Catégorie', p.category),
              if (p.code.isNotEmpty) info('Code-barres', p.code),
              info('Quantité', number(p.qty)),
              const Divider(),
              info('Prix d’achat HT', money(p.cost)),
              if (p.margin case final margin?) ...[
                info('Prix de vente HT', money(p.price)),
                info('Marge unitaire HT', money(margin)),
                if (p.cost != 0)
                  info(
                    'Taux de marge',
                    '${(margin * 100 / p.cost).toStringAsFixed(1).replaceAll('.', ',')} %',
                  ),
              ],
              info('Valeur du stock HT', money(p.cost * p.qty)),
              for (final (label, value) in [
                ('Description', p.description),
                ('Note interne', p.note),
              ])
                if (value.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(label, style: txt(14, medium)),
                  Text(value),
                ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  if (!p.archived)
                    FilledButton.icon(
                      onPressed: () => choose(ActionItem.quantity),
                      icon: const Icon(LucideIcons.slidersHorizontal, size: 17),
                      label: const Text('Quantité'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => choose(ActionItem.edit),
                    icon: const Icon(LucideIcons.pencil, size: 17),
                    label: const Text('Modifier'),
                  ),
                  OutlinedButton(
                    onPressed: () => choose(ActionItem.archive),
                    child: Text(p.archived ? 'Désarchiver' : 'Archiver'),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    onPressed: () => choose(ActionItem.delete),
                    icon: const Icon(LucideIcons.trash2, color: red),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
