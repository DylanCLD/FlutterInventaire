import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'data/catalogue.dart';
import 'data/inventory.dart';
import 'data/product.dart';
import 'screens/barcode_scan_screen.dart';
import 'screens/catalog.dart';
import 'screens/product_form.dart';
import 'screens/sections.dart';
import 'ui.dart';
import 'widgets/menu_lateral.dart';
import 'widgets/product_detail_sheet.dart';
import 'widgets/quantity_edit_sheet.dart';
import 'widgets/recall_notice.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    MobileScannerPlatform.instance.setBarcodeLibraryScriptUrl(
      'vendor/zxing.min.js',
    );
  }
  runApp(const InventaireApp());
}

class InventaireApp extends StatelessWidget {
  const InventaireApp({super.key, this.data});
  final Inventory? data;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Inventaire',
    theme: inventoryTheme(),
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: data == null ? const Startup() : Home(data!),
  );
}

class Startup extends StatefulWidget {
  const Startup({super.key});
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  Future<Inventory> opening = Inventory.open();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: opening,
    builder: (context, state) {
      if (state.hasData) return Home(state.requireData);
      return Scaffold(
        body: Center(
          child: state.hasError
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossible d’ouvrir l’inventaire local.'),
                    TextButton(
                      onPressed: () =>
                          setState(() => opening = Inventory.open()),
                      child: const Text('Réessayer'),
                    ),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
    },
  );
}

class Home extends StatefulWidget {
  const Home(this.data, {super.key});
  final Inventory data;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final scaffold = GlobalKey<ScaffoldState>();
  Inventory get data => widget.data;
  Section section = Section.products;
  String? category;
  int catalogKey = 0;

  @override
  void initState() {
    super.initState();
    // Affiche les rappels dès qu'ils sont lus, sans retarder l'ouverture.
    unawaited(loadRecalls());
  }

  Future<void> loadRecalls() async {
    try {
      await catalogue.loadRecalls();
      if (mounted) setState(() => recallRevision = -1);
    } catch (e) {
      debugPrint('Rappels indisponibles : $e');
    }
  }

  List<int> recallIds = const [];
  int recallRevision = -1;

  /// Produits du stock visés par un rappel, recalculés si les fiches changent.
  List<Product> get recalled {
    if (recallRevision != data.structure) {
      recallRevision = data.structure;
      recallIds = [
        for (final p in data.products.values)
          if (!p.archived && catalogue.recall(p.code) != null) p.id,
      ];
    }
    return [for (final id in recallIds) data.products[id]!];
  }

  void go(Section target, {String? filter}) {
    FocusScope.of(context).unfocus();
    scaffold.currentState?.closeDrawer();
    setState(() {
      section = target;
      category = filter;
      catalogKey++;
    });
  }

  Future<void> run(Future<void> task, [String? message]) async {
    try {
      await task;
      if (mounted && message != null) toast(context, message);
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is FormatException
              ? e.message
              : 'Modification non enregistrée. Vérifie le stockage local.',
        );
      }
    }
  }

  Future<void> edit({Product? p, String code = ''}) async {
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductForm(data, product: p, barcode: code),
    );
    if (done == true && mounted) {
      if (p == null) go(Section.products);
      toast(context, p == null ? 'Produit ajouté' : 'Produit modifié');
    }
  }

  Future<void> quantity(Product p) async {
    final n = await showDialog<int>(
      context: context,
      builder: (_) => QuantityEditSheet(title: p.name, initial: p.qty),
    );
    if (mounted && n != null && p.qty != n) {
      await run(
        data.save(p.withStock(qty: n), previous: p),
        'Quantité enregistrée',
      );
    }
  }

  /// Enchaîne les articles : le lecteur revient après chaque fiche,
  /// jusqu'au bouton retour.
  Future<void> scan() async {
    var last = '';
    while (true) {
      if (!mounted) return;
      final code = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => BarcodeScanScreen(last: last)),
      );
      if (!mounted || code == null || code.isEmpty) return;
      last = code;
      final p = data.byCode(code);
      if (p == null) {
        await edit(code: code);
      } else if (p.archived || catalogue.recall(code) != null) {
        await detail(p);
      } else {
        await quantity(p);
      }
    }
  }

  void archive(Product p) => run(
    data.save(p.withStock(archived: !p.archived), previous: p),
    p.archived ? 'Produit désarchivé' : 'Produit archivé',
  );
  Future<void> remove(Product p) async {
    if (await confirm(
          context,
          'Supprimer ce produit ?',
          '« ${p.name} » sera supprimé définitivement de l’inventaire.',
          'Supprimer',
        ) &&
        mounted) {
      await run(data.remove(p), 'Produit supprimé');
    }
  }

  Future<void> detail(Product p) async {
    final result = await showDialog<ActionItem>(
      context: context,
      builder: (_) => ProductDetailSheet(p, data.threshold),
    );
    if (!mounted) return;
    switch (result) {
      case ActionItem.quantity:
        await quantity(p);
      case ActionItem.edit:
        await edit(p: p);
      case ActionItem.archive:
        archive(p);
      case ActionItem.delete:
        await remove(p);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: data,
    builder: (context, _) {
      final size = MediaQuery.sizeOf(context);
      final width = size.width;
      final drawer = width < 760;
      final compact = width < 1160;
      final small =
          width < 630 || MediaQuery.textScalerOf(context).scale(14) > 18;
      final pad = width < 550
          ? 12.0
          : compact
          ? 20.0
          : 32.0;
      final sidebar = Sidebar(
        current: section,
        onSelect: go,
        compact: compact && !drawer,
        alerts: data.summary.low + data.summary.empty + recalled.length,
      );
      return Scaffold(
        key: scaffold,
        drawer: drawer ? Drawer(width: 244, child: sidebar) : null,
        body: Row(
          children: [
            if (!drawer) sidebar,
            Expanded(
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    small || size.height < 855 ? 12 : 26,
                    pad,
                    small || size.height < 855 ? 12 : 22,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (drawer)
                            IconButton(
                              icon: const Icon(LucideIcons.menu),
                              tooltip: 'Menu',
                              onPressed: () =>
                                  scaffold.currentState?.openDrawer(),
                            ),
                          Expanded(
                            child: Text(
                              section.label,
                              style: txt(small ? 22 : 30, bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (section == Section.products) ...[
                            if (small) ...[
                              IconButton(
                                onPressed: scan,
                                tooltip: 'Scanner',
                                icon: const Icon(LucideIcons.scanBarcode),
                              ),
                              const SizedBox(width: 6),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  foregroundColor: white,
                                  backgroundColor: blue,
                                ),
                                onPressed: edit,
                                tooltip: 'Ajouter un produit',
                                icon: const Icon(LucideIcons.plus),
                              ),
                            ] else ...[
                              OutlinedButton.icon(
                                onPressed: scan,
                                icon: const Icon(
                                  LucideIcons.scanBarcode,
                                  size: 20,
                                ),
                                label: const Text('Scanner'),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: edit,
                                icon: const Icon(LucideIcons.plus, size: 20),
                                label: const Text('Ajouter un produit'),
                              ),
                            ],
                          ],
                        ],
                      ),
                      SizedBox(height: small || size.height < 855 ? 12 : 24),
                      if (section == Section.alerts && recalled.isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: size.height * .3,
                          ),
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final p in recalled)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: RecallNotice(
                                    catalogue.recall(p.code)!,
                                    product: p.name,
                                    onTap: () => detail(p),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: section.catalog
                            ? Catalog(
                                key: ValueKey(catalogKey),
                                data: data,
                                section: section,
                                initialCategory: category,
                                onValue: () => go(Section.stats),
                                onOpen: detail,
                                onQuantity: quantity,
                                onEdit: (p) => edit(p: p),
                                onAdjust: (p, d) => run(data.adjust(p.id, d)),
                                onArchive: archive,
                                onDelete: remove,
                              )
                            : Sections(
                                data: data,
                                section: section,
                                onCategory: (c) =>
                                    go(Section.products, filter: c),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
