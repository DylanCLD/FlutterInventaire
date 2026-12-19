import 'package:flutter/material.dart';
import '../data/catalogue.dart';
import '../data/report.dart';
import '../ui.dart';

/// Rappel officiel d'un produit. Le code-barres ne suffit pas : seuls certains
/// lots peuvent être concernés.
class RecallNotice extends StatelessWidget {
  const RecallNotice(this.recall, {super.key, this.product, this.onTap});
  final Recall recall;
  final String? product;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final day = frenchDate(DateTime.parse(recall.date));
    return Material(
      color: pink,
      borderRadius: radius(),
      child: InkWell(
        borderRadius: radius(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.triangleAlert, color: red),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product == null
                          ? 'Rappel RappelConso du $day'
                          : '$product : rappel RappelConso du $day',
                      style: txt(14, bold, red),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Vérifie le lot. ${recall.reason}',
                      maxLines: product == null ? 6 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: txt(13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
