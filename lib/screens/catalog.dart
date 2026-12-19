import 'dart:async';
import 'package:flutter/material.dart';
import '../data/inventory.dart';
import '../data/product.dart';
import '../ui.dart';
import '../widgets/menu_lateral.dart';
import '../widgets/metrics.dart';
import '../widgets/pack.dart';

enum Order {
  added('Ajout'),
  name('Produit'),
  category('Catégorie'),
  cost('Achat HT'),
  price('Vente HT'),
  qty('Quantité'),
  status('Statut');

  const Order(this.label);
  final String label;
}

class Catalog extends StatefulWidget {
  const Catalog({
    super.key,
    required this.data,
    required this.section,
    this.initialCategory,
    required this.onValue,
    required this.onOpen,
    required this.onQuantity,
    required this.onAdjust,
    required this.onEdit,
    required this.onArchive,
    required this.onDelete,
  });
  final Inventory data;
  final Section section;
  final String? initialCategory;
  final VoidCallback onValue;
  final ValueChanged<Product> onOpen, onQuantity, onEdit, onArchive, onDelete;
  final void Function(Product, int) onAdjust;

  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  final search = TextEditingController();
  final scroll = ScrollController();
  Timer? debounce;
  String term = '';
  Stock? status;
  late String? category = widget.initialCategory;
  Order order = Order.added;
  bool descending = false, grid = false;
  Inventory get data => widget.data;
  bool get archived => widget.section == Section.archives;
  bool get alerts => widget.section == Section.alerts;
  int revision = -1;
  List<int> ids = [];
  bool get filtered => category != null || term.isNotEmpty || status != null;

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(Catalog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (category != null && !data.categories.contains(category)) {
      category = null;
    }
    if (alerts ||
        status != null ||
        order == Order.qty ||
        order == Order.status) {
      revision = -1;
    }
  }

  void filter(VoidCallback fn) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      fn();
      revision = -1;
    });
  }

  void clear() {
    debounce?.cancel();
    filter(() {
      term = '';
      search.clear();
      category = null;
      status = null;
    });
  }

  void sort(Order by) => filter(() {
    descending = order == by && !descending;
    order = by;
  });

  // Keep the list of matching IDs on a stock change unless stock affects membership/order.
  void refresh() {
    if (revision == data.structure) return;
    final tokens = term.split(RegExp(r'\s+'));
    final matches = data.products.values.where((p) {
      if (p.archived != archived ||
          (category != null && p.category != category)) {
        return false;
      }
      if (alerts && p.status(data.threshold) == Stock.available) return false;
      if (status != null && p.status(data.threshold) != status) return false;
      return term.isEmpty || tokens.every(p.searchKey.contains);
    }).toList();
    if (order != Order.added) {
      matches.sort((a, b) {
        final cmp = switch (order) {
          Order.name => a.name.compareTo(b.name),
          Order.category => a.category.compareTo(b.category),
          Order.cost => a.cost.compareTo(b.cost),
          Order.price => a.price.compareTo(b.price),
          Order.qty => a.qty.compareTo(b.qty),
          Order.status =>
            a
                .status(data.threshold)
                .index
                .compareTo(b.status(data.threshold).index),
          Order.added => 0,
        };
        return (cmp == 0 ? a.id.compareTo(b.id) : cmp) * (descending ? -1 : 1);
      });
    }
    ids = matches.map((p) => p.id).toList();
    revision = data.structure;
  }

  @override
  Widget build(BuildContext context) {
    refresh();
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 680;
        final short = bounds.maxHeight < 440;
        final metrics =
            widget.section == Section.products &&
            !short &&
            (bounds.maxWidth >= 620 || bounds.maxHeight > 525);
        final dense = bounds.maxHeight < 755;
        final gap = wide && !dense ? 22.0 : 12.0;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final width = bounds.maxWidth / scale;
        final cols = _Columns(width);
        return Column(
          children: [
            if (metrics) ...[
              Metrics(
                data.summary,
                selected: status,
                onStock: (s) {
                  clear();
                  filter(() => status = s);
                },
                onValue: widget.onValue,
              ),
              SizedBox(height: gap),
            ],
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: panel(),
                child: Column(
                  children: [
                    if (bounds.maxHeight > 134) tools(width),
                    if (!grid && !cols.small && !short) header(cols),
                    Expanded(
                      child: ids.isEmpty
                          ? empty()
                          : Scrollbar(
                              controller: scroll,
                              child: grid
                                  ? GridView.builder(
                                      controller: scroll,
                                      padding: const EdgeInsets.all(14),
                                      itemCount: ids.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: ((width - 16) / 225)
                                                .floor()
                                                .clamp(1, 8),
                                            mainAxisExtent:
                                                232 * scale.clamp(1.0, 2.0),
                                            mainAxisSpacing: 12,
                                            crossAxisSpacing: 12,
                                          ),
                                      itemBuilder: (context, i) =>
                                          tile(data.products[ids[i]]!),
                                    )
                                  : ListView.builder(
                                      controller: scroll,
                                      itemCount: ids.length,
                                      itemExtent:
                                          (cols.small
                                              ? 114
                                              : dense
                                              ? 68
                                              : 78) *
                                          scale.clamp(1.0, 2.0),
                                      itemBuilder: (context, i) =>
                                          row(data.products[ids[i]]!, cols),
                                    ),
                            ),
                    ),
                    if (!dense && wide) ...[
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 21,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${number(ids.length)} produit${ids.length > 1 ? 's' : ''}${filtered ? ' après filtrage' : ''}',
                              style: txt(13, FontWeight.w500, muted),
                            ),
                            const Spacer(),
                            if (filtered)
                              InkWell(
                                onTap: clear,
                                child: Text(
                                  'Réinitialiser',
                                  style: txt(13, medium, blue),
                                ),
                              )
                            else if (widget.section == Section.products)
                              Text(
                                '${number(data.summary.units)} unités en stock',
                                style: txt(13, FontWeight.w500, muted),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget empty() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SymbolTile(
            filtered
                ? LucideIcons.searchX
                : alerts
                ? LucideIcons.circleCheck
                : LucideIcons.packageOpen,
            size: 58,
          ),
          const SizedBox(height: 14),
          Text(
            filtered
                ? 'Aucun résultat'
                : alerts
                ? 'Aucune alerte'
                : archived
                ? 'Aucun produit archivé'
                : 'Ton inventaire est vide',
            style: txt(18, bold),
            textAlign: TextAlign.center,
          ),
          if (filtered)
            TextButton(
              onPressed: clear,
              child: const Text('Effacer les filtres'),
            )
          else if (widget.section == Section.products) ...[
            const SizedBox(height: 8),
            Text(
              'Ajoute un produit ou scanne son code-barres pour commencer.',
              textAlign: TextAlign.center,
              style: txt(14, normal, muted),
            ),
          ],
        ],
      ),
    ),
  );

  Widget menu(
    String title,
    IconData icon,
    List<String> options,
    int selected,
    ValueChanged<int> choose,
    bool tight,
  ) {
    return PopupMenuButton<int>(
      tooltip: title,
      position: PopupMenuPosition.under,
      onSelected: choose,
      itemBuilder: (context) => [
        for (final (i, label) in options.indexed)
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                Icon(
                  i == selected ? LucideIcons.check : null,
                  color: blue,
                  size: 17,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: txt(14, medium, i == selected ? blue : ink),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 46,
        padding: EdgeInsets.symmetric(horizontal: tight ? 11 : 14),
        decoration: panel(color: selected > 0 ? sky : white, r: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: selected > 0 ? blue : muted),
            if (!tight) ...[
              const SizedBox(width: 9),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 145),
                child: Text(
                  options[selected],
                  style: txt(13, medium, selected > 0 ? blue : ink),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(LucideIcons.chevronDown, size: 15),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> mobileFilter() async {
    FocusScope.of(context).unfocus();
    var group = category;
    var state = status;
    var by = order;
    var reverse = descending;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => Dialog(
          insetPadding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PanelTitle('Filtres et tri'),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: group ?? '',
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    items: [
                      for (final name in ['', ...data.categories])
                        DropdownMenuItem(
                          value: name,
                          child: Text(
                            name.isEmpty ? 'Toutes les catégories' : name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => update(() => group = v == '' ? null : v),
                  ),
                  if (!archived) ...[
                    const SizedBox(height: 18),
                    Text('Statut', style: txt(14, medium)),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final stock in [
                          null,
                          ...Stock.values.where(
                            (s) => !alerts || s != Stock.available,
                          ),
                        ])
                          ChoiceChip(
                            label: Text(stock?.label ?? 'Tous'),
                            selected: state == stock,
                            onSelected: (_) => update(() => state = stock),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<Order>(
                          initialValue: by,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Trier par',
                          ),
                          items: [
                            for (final o in Order.values)
                              DropdownMenuItem(value: o, child: Text(o.label)),
                          ],
                          onChanged: (o) => update(() => by = o!),
                        ),
                      ),
                      IconButton(
                        tooltip: reverse ? 'Décroissant' : 'Croissant',
                        onPressed: () => update(() => reverse = !reverse),
                        icon: Icon(
                          reverse ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Réinitialiser'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Appliquer'),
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
    if (!mounted || ok == null) return;
    filter(() {
      category = ok ? group : null;
      status = ok ? state : null;
      order = ok ? by : Order.added;
      descending = ok && reverse;
    });
  }

  Widget tools(double width) {
    final tight = width < 810;
    final cats = ['Toutes les catégories', ...data.categories];
    final statusList = [
      null,
      ...Stock.values.where((s) => !alerts || s != Stock.available),
    ];
    final searchBox = TextField(
      controller: search,
      style: txt(14, normal),
      decoration: InputDecoration(
        prefixIcon: const Icon(LucideIcons.search, size: 19),
        hintText: width < 965
            ? 'Rechercher…'
            : 'Rechercher un produit, un code-barres…',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        suffixIcon: ValueListenableBuilder(
          valueListenable: search,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Effacer la recherche',
                  icon: const Icon(LucideIcons.x, size: 17),
                  onPressed: () {
                    debounce?.cancel();
                    search.clear();
                    filter(() => term = '');
                  },
                ),
        ),
      ),
      onChanged: (q) {
        debounce?.cancel();
        debounce = Timer(
          const Duration(milliseconds: 110),
          () => filter(() => term = normalize(q)),
        );
      },
    );
    Widget mode(bool cards) => IconButton(
      tooltip: cards ? 'Vue grille' : 'Vue liste',
      style: IconButton.styleFrom(
        backgroundColor: grid == cards ? sky : white,
        foregroundColor: grid == cards ? blue : muted,
        minimumSize: const Size(44, 44),
        shape: RoundedRectangleBorder(borderRadius: radius(8)),
      ),
      onPressed: () {
        if (grid != cards) filter(() => grid = cards);
      },
      icon: Icon(cards ? LucideIcons.layoutGrid : LucideIcons.list, size: 19),
    );
    if (width < 540) {
      final marked =
          category != null ||
          status != null ||
          order != Order.added ||
          descending;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 6),
        child: Row(
          children: [
            Expanded(child: SizedBox(height: 46, child: searchBox)),
            const SizedBox(width: 5),
            IconButton(
              tooltip: 'Filtres et tri',
              onPressed: mobileFilter,
              icon: Badge(
                isLabelVisible: marked,
                backgroundColor: blue,
                child: Icon(
                  LucideIcons.slidersHorizontal,
                  color: marked ? blue : ink,
                ),
              ),
            ),
            mode(!grid),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.all(
        tight || MediaQuery.sizeOf(context).height < 855 ? 11 : 18,
      ),
      child: Row(
        children: [
          Expanded(child: SizedBox(height: 46, child: searchBox)),
          SizedBox(width: tight ? 8 : 16),
          menu(
            'Catégorie',
            LucideIcons.layers,
            cats,
            cats.indexOf(category ?? '').clamp(0, cats.length - 1),
            (i) => filter(() => category = i == 0 ? null : cats[i]),
            tight,
          ),
          if (!archived) ...[
            SizedBox(width: tight ? 6 : 10),
            menu(
              'Statut',
              LucideIcons.slidersHorizontal,
              [for (final s in statusList) s?.label ?? 'Tous les statuts'],
              statusList.indexOf(status),
              (i) => filter(() => status = statusList[i]),
              tight,
            ),
          ],
          if (grid || width < 660) ...[
            const SizedBox(width: 6),
            menu(
              'Trier',
              LucideIcons.arrowUpDown,
              Order.values.map((o) => o.label).toList(),
              order.index,
              (i) => sort(Order.values[i]),
              true,
            ),
          ],
          ...[
            const SizedBox(width: 14),
            Container(
              decoration: panel(r: 9),
              child: Row(children: [mode(false), mode(true)]),
            ),
          ],
        ],
      ),
    );
  }

  Widget header(_Columns c) {
    Widget title(Order by, {bool center = false}) => InkWell(
      onTap: () => sort(by),
      child: SizedBox(
        height: 46,
        child: Row(
          mainAxisAlignment: center
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(by.label, style: txt(12.5, medium, muted)),
              ),
            ),
            const SizedBox(width: 5),
            if (order == by)
              Icon(
                descending ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                size: 14,
                color: blue,
              )
            else if (by == Order.name || by == Order.qty)
              const Icon(LucideIcons.arrowUpDown, size: 13, color: muted),
          ],
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xfff8f9fc),
        border: Border.symmetric(horizontal: BorderSide(color: line)),
      ),
      child: c.layout(
        title(Order.name),
        title(Order.category),
        title(Order.cost),
        title(Order.price),
        title(Order.qty, center: true),
        title(Order.status),
        const SizedBox.shrink(),
      ),
    );
  }

  Widget more(Product p) => PopupMenuButton<String>(
    tooltip: 'Actions pour ${p.name}',
    icon: const Icon(LucideIcons.ellipsis, size: 21, color: muted),
    onSelected: (s) => switch (s) {
      'edit' => widget.onEdit(p),
      'archive' => widget.onArchive(p),
      'remove' => widget.onDelete(p),
      _ => widget.onOpen(p),
    },
    itemBuilder: (context) => [
      for (final (key, label, icon) in [
        ('view', 'Voir la fiche', LucideIcons.eye),
        ('edit', 'Modifier', LucideIcons.pencil),
        (
          'archive',
          archived ? 'Désarchiver' : 'Archiver',
          archived ? LucideIcons.archiveRestore : LucideIcons.archive,
        ),
        ('remove', 'Supprimer', LucideIcons.trash2),
      ])
        PopupMenuItem(
          value: key,
          child: Row(
            children: [
              Icon(icon, size: 17, color: key == 'remove' ? red : muted),
              const SizedBox(width: 12),
              Text(label, style: txt(14, medium, key == 'remove' ? red : ink)),
            ],
          ),
        ),
    ],
  );

  Widget stepper(Product p) {
    if (archived) {
      return Center(child: Text(number(p.qty), style: txt(15, medium)));
    }
    Widget step(int delta) => SizedBox(
      width: 44,
      height: 48,
      child: IconButton(
        tooltip: '${delta > 0 ? 'Ajouter' : 'Retirer'} une unité · ${p.name}',
        onPressed: p.qty + delta < 0 || p.qty + delta > maxQuantity
            ? null
            : () => widget.onAdjust(p, delta),
        icon: Icon(delta < 0 ? LucideIcons.minus : LucideIcons.plus, size: 16),
        color: ink,
      ),
    );
    return Center(
      child: SizedBox(
        width: 136,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(height: 36, decoration: panel(r: 9)),
            Row(
              children: [
                step(-1),
                Expanded(
                  child: InkWell(
                    onTap: () => widget.onQuantity(p),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(number(p.qty), style: txt(15, bold)),
                      ),
                    ),
                  ),
                ),
                step(1),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget text(String label, {TextStyle? style}) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: style ?? txt(14),
  );

  Widget row(Product p, _Columns c) {
    final badge = StatusBadge(archived ? null : p.status(data.threshold));
    if (c.small) {
      return Material(
        color: white,
        child: InkWell(
          onTap: () => widget.onOpen(p),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 6, 10, 5),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    PackIcon(p.pack, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          text(p.name, style: txt(14.5, medium)),
                          const SizedBox(height: 3),
                          text(
                            '${money(p.cost)} HT   ·   ${p.category}',
                            style: txt(13, normal, muted),
                          ),
                        ],
                      ),
                    ),
                    more(p),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(fit: BoxFit.scaleDown, child: badge),
                      ),
                    ),
                    SizedBox(width: 136, child: stepper(p)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    final info = Row(
      children: [
        ...[PackIcon(p.pack), const SizedBox(width: 13)],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text(p.name, style: txt(14, medium)),
              const SizedBox(height: 4),
              text(
                [
                  if (p.brand.isNotEmpty) p.brand,
                  if (!c.category) p.category,
                  if (p.brand.isEmpty && c.category)
                    p.code.isEmpty ? '—' : p.code,
                ].join(' · '),
                style: txt(12.5, normal, muted),
              ),
            ],
          ),
        ),
      ],
    );
    return Material(
      color: white,
      child: InkWell(
        onTap: () => widget.onOpen(p),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: line)),
          ),
          child: c.layout(
            info,
            text(p.category, style: txt(13.5, FontWeight.w500, muted)),
            text(money(p.cost)),
            text(p.price == 0 ? '—' : money(p.price), style: txt(14, medium)),
            stepper(p),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: badge),
            ),
            more(p),
          ),
        ),
      ),
    );
  }

  Widget tile(Product p) => Material(
    color: white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: line),
      borderRadius: radius(),
    ),
    child: InkWell(
      borderRadius: radius(),
      onTap: () => widget.onOpen(p),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [PackIcon(p.pack, size: 54), const Spacer(), more(p)],
            ),
            const SizedBox(height: 10),
            text(p.name, style: txt(15, bold)),
            text(p.category, style: txt(13, normal, muted)),
            const Spacer(),
            Row(
              children: [
                StatusBadge(archived ? null : p.status(data.threshold)),
                const Spacer(),
                Flexible(
                  child: FittedBox(
                    child: Text(money(p.cost), style: txt(14, bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            stepper(p),
          ],
        ),
      ),
    ),
  );
}

class _Columns {
  _Columns(this.width);
  final double width;
  bool get small => width < 620;
  bool get category => width >= 790;
  bool get sell => width >= 900;
  Widget layout(
    Widget product,
    Widget cat,
    Widget buy,
    Widget price,
    Widget qty,
    Widget status,
    Widget more,
  ) {
    return Padding(
      padding: EdgeInsets.only(left: small ? 12 : 21, right: small ? 2 : 10),
      child: Row(
        children: [
          Expanded(
            flex: width > 1050 ? 30 : 28,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: product,
            ),
          ),
          if (category)
            Expanded(
              flex: 16,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: cat,
              ),
            ),
          if (!small) Expanded(flex: 14, child: buy),
          if (sell) Expanded(flex: 13, child: price),
          SizedBox(
            width: small
                ? 130
                : width > 1050
                ? 184
                : 158,
            child: qty,
          ),
          if (!small) SizedBox(width: width > 1050 ? 132 : 115, child: status),
          SizedBox(width: 46, child: more),
        ],
      ),
    );
  }
}
