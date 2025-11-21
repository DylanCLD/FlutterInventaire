import 'package:flutter/material.dart';

/// Écran d'ajout manuel d'un produit.
/// Retourne un Map<String, dynamic> via Navigator.pop(context, produit)
/// si l'utilisateur valide le formulaire.
class AddProductManualScreen extends StatefulWidget {
  const AddProductManualScreen({
    super.key,
    this.initialCategories = const <String>[],
  });

  /// Liste de catégories existantes (optionnel, pour le menu déroulant).
  final List<String> initialCategories;

  @override
  State<AddProductManualScreen> createState() => _AddProductManualScreenState();
}

class _AddProductManualScreenState extends State<AddProductManualScreen> {
  final _formKey = GlobalKey<FormState>();

  // Champs
  final _nomCtrl = TextEditingController();
  final _marqueCtrl = TextEditingController();        // 🔹 NOUVEAU (optionnel)
  final _prixAchatCtrl = TextEditingController();
  final _prixVenteCtrl = TextEditingController();
  final _quantiteCtrl = TextEditingController(text: '1');
  final _descriptionCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();          // 🔹 NOUVEAU (sous description)

  String? _categorie; // sélection du dropdown (facultatif)
  bool _showCustomCat = false; // si l’utilisateur veut taper une nouvelle catégorie
  final _newCatCtrl = TextEditingController();

  // Calculs marge
  double get _prixAchat => _parseDouble(_prixAchatCtrl.text);
  double get _prixVente => _parseDouble(_prixVenteCtrl.text);
  int get _quantite => int.tryParse(_quantiteCtrl.text) ?? 0;

  double get _marge => _prixVente - _prixAchat;
  double get _margePct => _prixAchat == 0 ? 0 : (_marge / _prixAchat) * 100;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _marqueCtrl.dispose();       // 🔹 dispose
    _prixAchatCtrl.dispose();
    _prixVenteCtrl.dispose();
    _quantiteCtrl.dispose();
    _descriptionCtrl.dispose();
    _noteCtrl.dispose();         // 🔹 dispose
    _newCatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.initialCategories.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajout manuel'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Nom (obligatoire)
                TextFormField(
                  controller: _nomCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nom du produit *',
                    prefixIcon: Icon(Icons.label),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
                ),
                const SizedBox(height: 12),

                // 🔹 Marque (optionnel, pas d'astérisque)
                TextFormField(
                  controller: _marqueCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Marque',
                    prefixIcon: Icon(Icons.local_offer_outlined),
                  ),
                ),
                const SizedBox(height: 12),

                // Prix achat / vente
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prixAchatCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Prix d’achat (€) *',
                          prefixIcon: Icon(Icons.shopping_cart_checkout),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            _parseDouble(v) < 0 ? 'Valeur invalide' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _prixVenteCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Prix de vente (€) *',
                          prefixIcon: Icon(Icons.sell),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            _parseDouble(v) <= 0 ? 'Valeur invalide' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Affichage marge live
                _MargePreview(marge: _marge, margePct: _margePct),

                const SizedBox(height: 12),

                // Quantité (+ / -)
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantiteCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantité *',
                          prefixIcon: Icon(Icons.onetwothree),
                        ),
                        validator: (v) =>
                            (int.tryParse(v ?? '') ?? -1) < 0 ? 'Quantité invalide' : null,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: '−1',
                      onPressed: () {
                        final q = _quantite - 1;
                        if (q >= 0) setState(() => _quantiteCtrl.text = '$q');
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      tooltip: '+1',
                      onPressed: () {
                        final q = _quantite + 1;
                        setState(() => _quantiteCtrl.text = '$q');
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Catégorie (dropdown ou champ libre)
                if (!_showCustomCat)
                  DropdownButtonFormField<String>(
                    value: categories.contains(_categorie) ? _categorie : null,
                    items: [
                      ...categories.map(
                        (c) => DropdownMenuItem(value: c, child: Text(c)),
                      ),
                      const DropdownMenuItem(
                        value: '__new__',
                        child: Text('➕ Nouvelle catégorie…'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == '__new__') {
                        setState(() {
                          _showCustomCat = true;
                          _categorie = null;
                        });
                      } else {
                        setState(() => _categorie = val);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Catégorie (facultatif)',
                      prefixIcon: Icon(Icons.category),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _newCatCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nouvelle catégorie',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Annuler',
                        onPressed: () {
                          setState(() {
                            _showCustomCat = false;
                            _newCatCtrl.clear();
                          });
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                const SizedBox(height: 12),

                // Description
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description (optionnel)',
                    prefixIcon: Icon(Icons.notes),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),

                // 🔹 Note (sous la description)
                TextFormField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Note (optionnel)',
                    prefixIcon: Icon(Icons.sticky_note_2_outlined),
                  ),
                  maxLines: 3,
                ),

                const SizedBox(height: 20),

                // Boutons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Enregistrer'),
                        onPressed: _saveProduct,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _saveProduct() {
    if (!_formKey.currentState!.validate()) return;

    final categorie =
        _showCustomCat ? (_newCatCtrl.text.trim().isEmpty ? null : _newCatCtrl.text.trim()) : _categorie;

    final produit = <String, dynamic>{
      "nom": _nomCtrl.text.trim(),
      "marque": _marqueCtrl.text.trim(),             // 🔹 inclus dans le modèle
      "prixVente": _prixVente,
      "prixAchat": _prixAchat,
      "quantite": _quantite,
      "categorie": categorie ?? 'Non classé',
      "description": _descriptionCtrl.text.trim(),
      "note": _noteCtrl.text.trim(),                 // 🔹 inclus dans le modèle
      "marge": _marge,
      "margePercent": _margePct,
      "archive": false,
    };

    Navigator.pop(context, produit);
  }

  double _parseDouble(String? raw) {
    if (raw == null) return 0;
    final normalized = raw.replaceAll(',', '.').trim();
    return double.tryParse(normalized) ?? 0;
  }
}

class _MargePreview extends StatelessWidget {
  const _MargePreview({required this.marge, required this.margePct});
  final double marge;
  final double margePct;

  @override
  Widget build(BuildContext context) {
    final color = margePct >= 50
        ? Colors.green
        : (margePct >= 10 ? Colors.orange : Colors.red);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: color.withOpacity(0.10),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.trending_up, color: color),
          const SizedBox(width: 8),
          Text(
            "Marge : +${marge.toStringAsFixed(2)} €  (${margePct.isNaN ? '0' : margePct.toStringAsFixed(0)}%)",
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
