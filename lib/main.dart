import 'package:flutter/material.dart';
import 'widgets/add_product_button.dart';
import 'widgets/menu_lateral.dart';
import 'widgets/product_detail_sheet.dart';
import 'widgets/quantity_edit_sheet.dart';
import 'widgets/confirm_delete_dialog.dart';

import 'screens/add_product_manual.dart';
import 'screens/edit_product_screen.dart';
import 'screens/add_product_barcode.dart';
import 'screens/barcode_scan_screen.dart';

void main() => runApp(const InventaireApp());

class InventaireApp extends StatelessWidget {
  const InventaireApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Inventaire',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const InventaireScreen(),
    );
  }
}

class InventaireScreen extends StatefulWidget {
  const InventaireScreen({super.key});

  @override
  State<InventaireScreen> createState() => _InventaireScreenState();
}

class _InventaireScreenState extends State<InventaireScreen> {
  AppSection _current = AppSection.inventaire;

  final List<Map<String, dynamic>> _produits = [
    {
      "nom": "Coca-Cola 33cl",
      "marque": "Coca-Cola",
      "prixVente": 1.50,
      "prixAchat": 0.80,
      "quantite": 18,
      "categorie": "Boissons",
      // "codeBarre": "1234567890123",
    },
    {
      "nom": "Kinder Bueno",
      "marque": "Ferrero",
      "prixVente": 1.80,
      "prixAchat": 0.90,
      "quantite": 24,
      "categorie": "Snacks",
      // "codeBarre": "2345678901234",
    },
    {
      "nom": "Pepsi 50cl",
      "marque": "Pepsi",
      "prixVente": 1.60,
      "prixAchat": 0.90,
      "quantite": 5,
      "categorie": "Boissons",
      // "codeBarre": "3456789012345",
    },
  ];

  String _query = "";

  // ===== Helpers archive =====
  bool _isArchived(Map<String, dynamic> p) =>
      (p["categorie"]?.toString().toLowerCase() ?? "") == "archives";

  void _archiveProduct(Map<String, dynamic> p) {
    if (_isArchived(p)) return;
    setState(() {
      p["prevCategorie"] = p["categorie"];
      p["categorie"] = "Archives";
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Archivé : ${p["nom"]} → Archives")),
    );
  }

  void _unarchiveProduct(Map<String, dynamic> p) {
    final prev = (p["prevCategorie"] ?? "").toString();
    setState(() {
      p["categorie"] = prev.isNotEmpty ? prev : "Non classé";
      p.remove("prevCategorie");
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Désarchivé : ${p["nom"]} → ${p["categorie"]}")),
    );
  }

  void _deleteProduct(Map<String, dynamic> p) {
    setState(() => _produits.remove(p));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Supprimé : ${p["nom"]}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showArchived = _current == AppSection.archives;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleForSection(_current)),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: MenuLateral(
        currentSection: _current,
        onSelect: (section) {
          setState(() => _current = section);
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child:
            (_current == AppSection.inventaire || _current == AppSection.archives)
                ? _buildInventaire(archived: showArchived)
                : _buildPlaceholder(_titleForSection(_current)),
      ),
      floatingActionButton:
          _current == AppSection.inventaire ? _fabInventaire(context) : null,
    );
  }

  // -------- Inventaire / Archives UI --------
  Widget _buildInventaire({required bool archived}) {
    final q = _query.toLowerCase();

    final filtered = _produits.where((p) {
      final matchesArchive = _isArchived(p) == archived;
      final matchesQuery =
          p["nom"].toString().toLowerCase().contains(q) ||
          (p["categorie"]?.toString().toLowerCase() ?? "").contains(q) ||
          (p["marque"]?.toString().toLowerCase() ?? "").contains(q);
      return matchesArchive && matchesQuery;
    }).toList();

    return Column(
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: archived
                ? 'Rechercher dans les archives…'
                : 'Rechercher (nom, catégorie, marque)…',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Expanded(
            child: Center(child: Text("Aucun produit.")),
          )
        else
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final p = filtered[i];
                final stockBas = (p["quantite"] as int) <= 5;
                final vente = (p["prixVente"] as num).toDouble();
                final achat = (p["prixAchat"] as num).toDouble();
                final marge = vente - achat;
                final pct = achat == 0 ? 0 : (marge / achat) * 100;
                final marque = (p["marque"] ?? '').toString();

                return Dismissible(
                  key: ValueKey(p),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.indigo.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(Icons.tune, color: Colors.indigo),
                        SizedBox(width: 8),
                        Text(
                          "Quantité",
                          style: TextStyle(color: Colors.indigo),
                        ),
                      ],
                    ),
                  ),
                  confirmDismiss: (dir) async {
                    if (dir == DismissDirection.endToStart) {
                      final newQty = await showModalBottomSheet<int>(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => QuantityEditSheet(
                          initialQuantity: p["quantite"] as int,
                        ),
                      );
                      if (newQty != null) {
                        setState(() => p["quantite"] = newQty);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "Quantité mise à jour : ${p["nom"]} → $newQty",
                            ),
                          ),
                        );
                      }
                    }
                    return false; // on ne supprime jamais la ligne
                  },
                  child: Card(
                    elevation: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      title: Text(
                        p["nom"],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        (marque.isNotEmpty ? "Marque : $marque\n" : "") +
                            "Catégorie : ${p["categorie"]}\n"
                            "Vente : ${vente.toStringAsFixed(2)} €  |  "
                            "Achat : ${achat.toStringAsFixed(2)} €  |  "
                            "Marge : +${marge.toStringAsFixed(2)} € (${pct.toStringAsFixed(0)}%)",
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Qté: ${p["quantite"]}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: stockBas ? Colors.red : Colors.black,
                            ),
                          ),
                          if (stockBas)
                            const Icon(Icons.warning,
                                color: Colors.red, size: 18),
                        ],
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          builder: (_) {
                            return ProductDetailSheet(
                              produit: p,
                              onArchive: () => _archiveProduct(p),
                              onUnarchive: () => _unarchiveProduct(p),
                              onDelete: () async {
                                final ok =
                                    await showConfirmDeleteDialog(
                                  context,
                                  p["nom"].toString(),
                                );
                                if (ok) _deleteProduct(p);
                              },
                              onEdit: () async {
                                final existingCats = _produits
                                    .map((e) =>
                                        e["categorie"]?.toString() ?? '')
                                    .where((c) => c.isNotEmpty)
                                    .toSet()
                                  ..add("Archives");

                                final updated =
                                    await Navigator.push<Map<String, dynamic>>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditProductScreen(
                                      product: p,
                                      initialCategories:
                                          existingCats.toList()..sort(),
                                    ),
                                  ),
                                );

                                if (updated != null) {
                                  setState(() {
                                    final idx = _produits.indexOf(p);
                                    if (idx != -1) {
                                      _produits[idx] = updated;
                                      if ((updated["categorie"]
                                                      ?.toString()
                                                      .toLowerCase() ??
                                                  "") ==
                                              "archives" &&
                                          (p["prevCategorie"] == null ||
                                              (p["prevCategorie"] as String)
                                                  .isEmpty)) {
                                        _produits[idx]["prevCategorie"] =
                                            p["categorie"];
                                      }
                                    }
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Produit modifié"),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  // -------- FAB / ajout produits --------
  Widget _fabInventaire(BuildContext context) {
    return AddProductButton(
      // 1) Ajout via code-barres
      onScanBarcode: () async {
        final code = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => const BarcodeScanScreen(),
          ),
        );

        if (code == null || code.isEmpty) return;

        // produit déjà présent ?
        Map<String, dynamic>? existing;
        for (final p in _produits) {
          if ((p["codeBarre"] ?? "") == code) {
            existing = p;
            break;
          }
        }

        // déjà en stock -> juste quantité via QuantityEditSheet
        if (existing != null) {
          final int currentQty = (existing["quantite"] as int?) ?? 0;

          final newQty = await showModalBottomSheet<int>(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (_) =>
                QuantityEditSheet(initialQuantity: currentQty),
          );

          if (newQty != null && newQty != currentQty) {
            setState(() {
              existing!["quantite"] = newQty;
            });

            final diff = newQty - currentQty;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  "Quantité mise à jour pour ${existing["nom"]} "
                  "(${diff >= 0 ? "+" : ""}$diff → $newQty)",
                ),
              ),
            );
          }
          return;
        }

        // nouveau produit -> écran d'ajout pré-rempli
        final existingCats = _produits
            .map((p) => p["categorie"]?.toString() ?? '')
            .where((c) => c.isNotEmpty)
            .toSet()
          ..add("Archives");

        final result = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(
            builder: (_) => AddProductBarcodeScreen(
              initialCategories: existingCats.toList()..sort(),
              initialBarcode: code,
            ),
          ),
        );

        if (result == null) return;

        // quantité via QuantityEditSheet
        final newQty = await showModalBottomSheet<int>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (_) => const QuantityEditSheet(initialQuantity: 0),
        );

        result["quantite"] = (newQty != null && newQty > 0) ? newQty : 0;
        setState(() => _produits.add(result));

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Produit ajouté : ${result["nom"]} (Qté: ${result["quantite"]})",
            ),
          ),
        );
      },

      // 2) Scan visuel (stub)
      onScanVisual: () => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Scan visuel (à implémenter)…")),
      ),

      // 3) Ajout manuel
      onAddManual: () async {
        final existingCats = _produits
            .map((p) => p["categorie"]?.toString() ?? '')
            .where((c) => c.isNotEmpty)
            .toSet()
          ..add("Archives");

        final result = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(
            builder: (_) => AddProductManualScreen(
              initialCategories: existingCats.toList()..sort(),
            ),
          ),
        );

        if (result != null) {
          setState(() => _produits.add(result));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Produit ajouté : ${result["nom"]}")),
          );
        }
      },
    );
  }

  // -------- Placeholder autres onglets --------
  Widget _buildPlaceholder(String title) {
    return Center(
      child: Text(
        "$title\n(écran en cours de création)",
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
      ),
    );
  }

  String _titleForSection(AppSection s) {
    switch (s) {
      case AppSection.inventaire:
        return "Inventaire";
      case AppSection.facture:
        return "Facture";
      case AppSection.archives:
        return "Archives";
      case AppSection.logs:
        return "Logs (Historique)";
      case AppSection.statistiques:
        return "Statistiques";
      case AppSection.alertes:
        return "Alertes (Stock bas)";
      case AppSection.categories:
        return "Catégories";
      case AppSection.export:
        return "Export";
      case AppSection.parametres:
        return "Paramètres";
      case AppSection.compte:
        return "Compte";
    }
  }
}
