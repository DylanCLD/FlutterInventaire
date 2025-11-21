import 'package:flutter/material.dart';

class ProductDetailSheet extends StatelessWidget {
  const ProductDetailSheet({
    super.key,
    required this.produit,
    this.onEdit,
    this.onArchive,
    this.onUnarchive,
    this.onDelete,
  });

  final Map<String, dynamic> produit;

  final VoidCallback? onEdit;
  final VoidCallback? onArchive;    // ⇦ archive vers "Archives"
  final VoidCallback? onUnarchive;  // ⇦ désarchive vers ancienne catégorie
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final double prixVente = (produit["prixVente"] as num?)?.toDouble() ?? 0;
    final double prixAchat = (produit["prixAchat"] as num?)?.toDouble() ?? 0;
    final int quantite = (produit["quantite"] as int?) ?? 0;
    final String nom = (produit["nom"] ?? "").toString();
    final String marque = (produit["marque"] ?? "").toString();
    final String categorie = (produit["categorie"] ?? "Non classé").toString();
    final String description = (produit["description"] ?? "").toString();
    final String note = (produit["note"] ?? "").toString();

    final bool isArchived = categorie.toLowerCase() == 'archives';

    final double marge = prixVente - prixAchat;
    final double margePct = prixAchat == 0 ? 0 : (marge / prixAchat) * 100;

    Color margeColor;
    if (margePct >= 50) {
      margeColor = Colors.green;
    } else if (margePct >= 10) {
      margeColor = Colors.orange;
    } else {
      margeColor = Colors.red;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      nom.isEmpty ? "Sans nom" : nom,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text("Qté", style: TextStyle(fontSize: 12, color: Colors.black54)),
                      Text("$quantite", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  )
                ],
              ),

              const SizedBox(height: 4),
              if (marque.trim().isNotEmpty)
                Text("Marque : $marque",
                    style: const TextStyle(fontSize: 14, color: Colors.black87, fontStyle: FontStyle.italic)),

              const SizedBox(height: 12),
              _infoLine(icon: Icons.category, label: "Catégorie", value: categorie),

              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.indigo.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoLine(icon: Icons.sell, label: "Prix de vente", value: "${prixVente.toStringAsFixed(2)} €"),
                    const SizedBox(height: 6),
                    _infoLine(icon: Icons.shopping_cart_checkout, label: "Prix d'achat", value: "${prixAchat.toStringAsFixed(2)} €"),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.trending_up, color: margeColor, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Marge : +${marge.toStringAsFixed(2)} € (${margePct.isNaN ? '0' : margePct.toStringAsFixed(0)}%)",
                            style: TextStyle(fontWeight: FontWeight.w600, color: margeColor),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              _sectionTextBlock(
                title: "Description",
                text: description,
                icon: Icons.notes,
                placeholder: "Aucune description.",
              ),
              const SizedBox(height: 16),
              _sectionTextBlock(
                title: "Note interne",
                text: note,
                icon: Icons.sticky_note_2_outlined,
                placeholder: "Aucune note.",
              ),
              const SizedBox(height: 24),

              // Boutons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit),
                      label: const Text("Modifier"),
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (onEdit != null) onEdit!();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(isArchived ? Icons.unarchive : Icons.archive),
                      label: Text(isArchived ? "Désarchiver" : "Archiver"),
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (isArchived) {
                          if (onUnarchive != null) onUnarchive!();
                        } else {
                          if (onArchive != null) onArchive!();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: const Text("Supprimer"),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.redAccent, foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (onDelete != null) onDelete!();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Fermer"))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoLine({required IconData icon, required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.black87),
        const SizedBox(width: 8),
        Expanded(child: Text("$label : $value", style: const TextStyle(fontSize: 14, color: Colors.black87))),
      ],
    );
  }

  Widget _sectionTextBlock({
    required String title,
    required String text,
    required IconData icon,
    required String placeholder,
  }) {
    final bool empty = text.trim().isEmpty;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.black87),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  empty ? placeholder : text,
                  style: TextStyle(
                    fontSize: 14,
                    color: empty ? Colors.black45 : Colors.black87,
                    fontStyle: empty ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
