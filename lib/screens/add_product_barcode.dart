import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Regroupe les infos récupérées depuis des APIs externes
class ExternalProductData {
  final String? name;
  final String? brand;
  final String? description;
  final String? category;

  ExternalProductData({
    this.name,
    this.brand,
    this.description,
    this.category,
  });

  bool get isEmpty =>
      (name == null || name!.isEmpty) &&
      (brand == null || brand!.isEmpty) &&
      (description == null || description!.isNotEmpty == false) &&
      (category == null || category!.isEmpty);
}

class AddProductBarcodeScreen extends StatefulWidget {
  final List<String> initialCategories;
  final String initialBarcode;

  const AddProductBarcodeScreen({
    super.key,
    required this.initialCategories,
    required this.initialBarcode,
  });

  @override
  State<AddProductBarcodeScreen> createState() =>
      _AddProductBarcodeScreenState();
}

class _AddProductBarcodeScreenState extends State<AddProductBarcodeScreen> {
  final TextEditingController _barcode = TextEditingController();
  final TextEditingController _nom = TextEditingController();
  final TextEditingController _marque = TextEditingController();
  final TextEditingController _prixVente = TextEditingController();
  final TextEditingController _prixAchat = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _note = TextEditingController();

  String _selectedCategory = "";

  @override
  void initState() {
    super.initState();

    if (widget.initialCategories.isNotEmpty) {
      _selectedCategory = widget.initialCategories.first;
    }

    _barcode.text = widget.initialBarcode;

    // Après le premier rendu : auto-fill + pop-up prix
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _autoFillFromSources(widget.initialBarcode);
      await _askPricesOnly();
    });
  }

  // =============== MULTI-SOURCES ===============
  Future<void> _autoFillFromSources(String code) async {
    ExternalProductData? temp;

    // 1) OpenFoodFacts
    temp ??= await _fetchFromOpenFoodFacts(code);

    // 2) Future API Carrefour / base perso (stub)
    temp ??= await _fetchFromSecondApi(code);

    if (temp == null || temp.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Aucune info trouvée pour ce code-barres.")),
      );
      return;
    }

    final data = temp;

    setState(() {
      if (data.name != null && data.name!.isNotEmpty) {
        _nom.text = data.name!;
      }
      if (data.brand != null && data.brand!.isNotEmpty) {
        _marque.text = data.brand!;
      }
      if (data.description != null &&
          data.description!.isNotEmpty &&
          _description.text.isEmpty) {
        _description.text = data.description!;
      }

      if (data.category != null && data.category!.isNotEmpty) {
        final existing = widget.initialCategories.firstWhere(
          (c) => c.toLowerCase() == data.category!.toLowerCase(),
          orElse: () => '',
        );
        if (existing.isNotEmpty) {
          _selectedCategory = existing;
        }
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Champs pré-remplis depuis les sources externes."),
      ),
    );
  }

  // ---- Source 1 : OpenFoodFacts ----
  Future<ExternalProductData?> _fetchFromOpenFoodFacts(String code) async {
    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v0/product/$code.json',
    );

    try {
      final resp = await http.get(uri);

      if (resp.statusCode != 200) {
        debugPrint("OpenFoodFacts status: ${resp.statusCode}");
        return null;
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (data['status'] != 1 || data['product'] == null) {
        debugPrint("OpenFoodFacts: produit non trouvé pour $code");
        return null;
      }

      final product = data['product'] as Map<String, dynamic>;

      final nom = (product['product_name'] ?? '').toString().trim();
      final marque = (product['brands'] ?? '').toString().trim();
      final generic = (product['generic_name'] ?? '').toString().trim();
      final categoriesStr = (product['categories'] ?? '').toString();

      String? catFromApi;
      if (categoriesStr.isNotEmpty) {
        final parts = categoriesStr.split(',').map((e) => e.trim()).toList();
        if (parts.isNotEmpty) {
          catFromApi = parts.first;
        }
      }

      return ExternalProductData(
        name: nom.isEmpty ? null : nom,
        brand: marque.isEmpty ? null : marque,
        description: generic.isEmpty ? null : generic,
        category: catFromApi,
      );
    } catch (e) {
      debugPrint("Erreur OpenFoodFacts : $e");
      return null;
    }
  }

  // ---- Source 2 : future API Carrefour / base maison ----
  Future<ExternalProductData?> _fetchFromSecondApi(String code) async {
    // Pour l'instant : rien
    return null;
  }

  // =============== POP-UP PRIX UNIQUEMENT ===============
  Future<void> _askPricesOnly() async {
    final pvController = TextEditingController(text: _prixVente.text);
    final paController = TextEditingController(text: _prixAchat.text);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + bottomInset,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Prix du produit",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pvController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: "Prix de vente",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: paController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: "Prix d'achat",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text("Fermer"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text("Valider"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _prixVente.text = pvController.text;
        _prixAchat.text = paController.text;
      });
    }
  }

  // ---------- Sauvegarde ----------
  void _save() {
    if (_nom.text.isEmpty ||
        _prixVente.text.isEmpty ||
        _prixAchat.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("Nom, prix de vente et prix d'achat sont obligatoires."),
        ),
      );
      return;
    }

    final data = {
      "nom": _nom.text.trim(),
      "marque": _marque.text.trim(),
      "prixVente": double.tryParse(_prixVente.text) ?? 0.0,
      "prixAchat": double.tryParse(_prixAchat.text) ?? 0.0,
      "quantite": 0, // la quantité sera gérée ensuite via QuantityEditSheet
      "categorie": _selectedCategory,
      "codeBarre": _barcode.text.trim(),
      "description": _description.text.trim(),
      "note": _note.text.trim(),
    };

    Navigator.pop(context, data);
  }

  @override
  Widget build(BuildContext context) {
    final hasCats = widget.initialCategories.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Ajouter via code-barres"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _barcode,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: "Code-barres",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _nom,
              decoration: const InputDecoration(
                labelText: "Nom du produit *",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _marque,
              decoration: const InputDecoration(
                labelText: "Marque (optionnel)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _prixVente,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: "Prix de vente *",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _prixAchat,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: "Prix d'achat *",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              value: hasCats ? _selectedCategory : null,
              decoration: const InputDecoration(
                labelText: "Catégorie",
                border: OutlineInputBorder(),
              ),
              items: widget.initialCategories
                  .map(
                    (cat) => DropdownMenuItem(
                      value: cat,
                      child: Text(cat),
                    ),
                  )
                  .toList(),
              onChanged: hasCats
                  ? (v) => setState(() => _selectedCategory = v ?? "")
                  : null,
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Description",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: "Note interne",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Fermer"),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _save,
                    child: const Text("Enregistrer"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
