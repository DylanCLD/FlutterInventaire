import 'package:flutter/material.dart';
import '../data/catalogue.dart';
import '../data/inventory.dart';
import '../data/product.dart';
import '../ui.dart';
import '../widgets/pack.dart';
import '../widgets/recall_notice.dart';
import 'barcode_scan_screen.dart';

class ProductForm extends StatefulWidget {
  const ProductForm(this.data, {super.key, this.product, this.barcode = ''});
  final Inventory data;
  final Product? product;
  final String barcode;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final key = GlobalKey<FormState>();
  Product? get p => widget.product;
  late final fields = [
    p?.name ?? '',
    p?.brand ?? '',
    p?.category ?? '',
    p?.code ?? widget.barcode,
    p == null ? '' : money(p!.cost, unit: false),
    p == null || p!.price == 0 ? '' : money(p!.price, unit: false),
    p?.qty.toString() ?? '1',
    p?.description ?? '',
    p?.note ?? '',
  ].map((text) => TextEditingController(text: text)).toList();
  late Pack pack = p?.pack ?? Pack.box;
  String? error;
  bool busy = false;
  bool packChosen = false;
  // Dernier code recherché, pour ignorer une réponse arrivée trop tard.
  String looked = '';
  String? hint;

  @override
  void initState() {
    super.initState();
    packChosen = p != null;
    if (p == null) lookup();
  }

  /// Complète les champs vides avec le catalogue hors ligne.
  Future<void> lookup() async {
    final code = value(3);
    if (code == looked) return;
    looked = code;
    if (!Catalogue.validGtin(code) || widget.data.byCode(code) != null) {
      setState(() => hint = null);
      return;
    }
    CatalogueEntry? found;
    try {
      found = await catalogue.find(code);
    } catch (_) {
      // Le catalogue est une aide : la saisie manuelle reste possible.
    }
    if (!mounted || looked != code) return;
    setState(() {
      if (found == null) {
        hint = 'Code absent du catalogue. Complète la fiche à la main.';
        return;
      }
      for (final (i, text) in [
        (0, found.name),
        (1, found.brand),
        (2, found.category),
      ]) {
        if (value(i).isEmpty) fields[i].text = text;
      }
      if (!packChosen) pack = Pack.guess(value(0), value(2));
      hint =
          'Fiche préremplie avec ${found.source}${found.ecolabel ? ', produit certifié EU Ecolabel' : ''}. Vérifie le nom, puis saisis le prix et la quantité.';
    });
  }

  String value(int i) => fields[i].text.trim();
  @override
  void dispose() {
    for (final f in fields) {
      f.dispose();
    }
    super.dispose();
  }

  String? validate(int i) {
    final v = value(i);
    if (i == 0 && v.isEmpty) return 'Nom obligatoire';
    if (i == 3 && v.isNotEmpty) {
      final other = widget.data.byCode(v);
      if (other != null && other.id != p?.id) {
        return 'Déjà utilisé par ${other.name}${other.archived ? ' (archives)' : ''}';
      }
    }
    if (i == 5 && v.isEmpty) return null;
    if ((i == 4 || i == 5) && parseMoney(v) == null) {
      return 'Prix requis, ex. 1,50';
    }
    if (i == 6 && !RegExp(r'^\d{1,6}$').hasMatch(v)) return 'De 0 à 999 999';
    return null;
  }

  Future<void> save() async {
    if (busy) return;
    if (!key.currentState!.validate()) {
      setState(() => error = 'Vérifie les champs signalés.');
      return;
    }
    final cat = widget.data.categories
        .where((c) => c.toLowerCase() == value(2).toLowerCase())
        .firstOrNull;
    final result = Product(
      id: p?.id ?? 0,
      name: value(0),
      brand: value(1),
      category: cat ?? (value(2).isEmpty ? 'Non classé' : value(2)),
      code: value(3),
      cost: parseMoney(value(4))!,
      price: parseMoney(value(5)) ?? 0,
      qty: int.parse(value(6)),
      description: value(7),
      note: value(8),
      archived: p?.archived ?? false,
      pack: packChosen ? pack : Pack.guess(value(0), value(2)),
    );
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.data.save(result, previous: p);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is FormatException
              ? e.message
              : 'Enregistrement impossible. Vérifie le stockage disponible.';
        });
      }
    }
  }

  Widget field(int i, String label, {Widget? suffix}) => TextFormField(
    controller: fields[i],
    validator: (_) => validate(i),
    maxLines: i > 6 ? 2 : 1,
    enabled: !busy,
    onChanged: i == 3 ? (_) => lookup() : null,
    keyboardType: i == 4 || i == 5
        ? const TextInputType.numberWithOptions(decimal: true)
        : i == 6
        ? TextInputType.number
        : null,
    textInputAction: i > 6 ? TextInputAction.newline : TextInputAction.next,
    style: txt(15),
    decoration: InputDecoration(labelText: label, suffixIcon: suffix),
  );

  Future<void> pickPack() async {
    final next = await showDialog<Pack>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Illustration du produit'),
        children: [
          SizedBox(
            width: 410,
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final kind in Pack.values)
                  InkWell(
                    onTap: () => Navigator.pop(ctx, kind),
                    child: SizedBox(
                      width: 90,
                      height: 84,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PackIcon(kind),
                          Text(kind.label, style: txt(13)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (next != null && mounted) {
      setState(() {
        pack = next;
        packChosen = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return PopScope(
      canPop: !busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final narrow = bounds.maxWidth < 430;
              Widget pair(Widget a, Widget b) => narrow
                  ? Column(children: [a, gap, b])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: a),
                        const SizedBox(width: 14),
                        Expanded(child: b),
                      ],
                    );
              return IgnorePointer(
                ignoring: busy,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(narrow ? 16 : 26),
                  child: Form(
                    key: key,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PanelTitle(
                          p == null
                              ? 'Ajouter un produit'
                              : 'Modifier le produit',
                        ),
                        gap,
                        if (hint != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: sky,
                              borderRadius: radius(10),
                            ),
                            child: Text(hint!, style: txt(13.5)),
                          ),
                          gap,
                        ],
                        if (catalogue.recall(value(3)) case final recall?) ...[
                          RecallNotice(recall),
                          gap,
                        ],
                        Row(
                          children: [
                            Tooltip(
                              message: 'Choisir une illustration',
                              child: InkWell(
                                onTap: pickPack,
                                child: Badge(
                                  backgroundColor: blue,
                                  alignment: Alignment.bottomRight,
                                  label: const Icon(
                                    LucideIcons.pencil,
                                    size: 11,
                                    color: white,
                                  ),
                                  child: PackIcon(pack, size: 54),
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(child: field(0, 'Nom du produit *')),
                          ],
                        ),
                        gap,
                        pair(
                          field(1, 'Marque'),
                          field(
                            2,
                            'Catégorie',
                            suffix: PopupMenuButton<String>(
                              tooltip: 'Choisir une catégorie',
                              icon: const Icon(LucideIcons.chevronDown),
                              onSelected: (s) => fields[2].text = s,
                              itemBuilder: (context) => [
                                for (final c in widget.data.suggestions)
                                  PopupMenuItem(value: c, child: Text(c)),
                              ],
                            ),
                          ),
                        ),
                        gap,
                        pair(
                          field(
                            3,
                            'Code-barres',
                            suffix: IconButton(
                              tooltip: 'Scanner',
                              icon: const Icon(LucideIcons.scanBarcode),
                              onPressed: () async {
                                final s = await Navigator.push<String>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BarcodeScanScreen(),
                                  ),
                                );
                                if (s != null && mounted) {
                                  fields[3].text = s;
                                  await lookup();
                                }
                              },
                            ),
                          ),
                          field(6, 'Quantité *'),
                        ),
                        gap,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: field(4, 'Achat HT (€) *')),
                            const SizedBox(width: 14),
                            Expanded(child: field(5, 'Vente HT (€)')),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ListenableBuilder(
                          listenable: Listenable.merge([fields[4], fields[5]]),
                          builder: (context, child) {
                            final cost = parseMoney(value(4)),
                                price = parseMoney(value(5));
                            return Text(
                              'Marge unitaire HT   ${cost == null || price == null ? '—' : money(price - cost)}',
                              style: txt(
                                13,
                                medium,
                                price != null && cost != null && price < cost
                                    ? red
                                    : muted,
                              ),
                            );
                          },
                        ),
                        gap,
                        pair(field(7, 'Description'), field(8, 'Note interne')),
                        gap,
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(error!, style: txt(14, medium, red)),
                          ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Annuler'),
                            ),
                            FilledButton(
                              onPressed: busy ? null : save,
                              child: Text(
                                busy
                                    ? 'En cours…'
                                    : p == null
                                    ? 'Ajouter'
                                    : 'Enregistrer',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
