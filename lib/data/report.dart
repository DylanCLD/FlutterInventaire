import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';
import 'inventory.dart';
import 'product.dart';

typedef ReportInput = ({
  List<Product> products,
  Shop shop,
  DateTime date,
  bool withEmpty,
  ByteData regular,
  ByteData bold,
});

String frenchDate(DateTime d) =>
    '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}/${d.year}';

/// Inventaire de stock valorisé au prix d'achat hors taxes, groupé par rayon.
/// Fonction autonome : elle tourne dans un isolat pour ne pas figer l'écran.
Future<Uint8List> inventoryPdf(ReportInput input) {
  final regular = Font.ttf(input.regular), strong = Font.ttf(input.bold);
  const ink = PdfColor.fromInt(0xff141e34),
      muted = PdfColor.fromInt(0xff5d6b83),
      line = PdfColor.fromInt(0xffd9dfeb),
      pale = PdfColor.fromInt(0xfff2f5fa),
      blue = PdfColor.fromInt(0xff215cec);
  TextStyle style(double size, {bool bold = false, PdfColor color = ink}) =>
      TextStyle(
        font: bold ? strong : regular,
        fontSize: size,
        color: color,
        lineSpacing: 1.5,
      );

  final products = [
    for (final p in input.products)
      if (!p.archived && (input.withEmpty || p.qty > 0)) p,
  ];
  final groups = <String, List<Product>>{};
  for (final p in products) {
    (groups[p.category] ??= []).add(p);
  }
  final names = groups.keys.toList()
    ..sort((a, b) => normalize(a).compareTo(normalize(b)));
  for (final g in groups.values) {
    g.sort((a, b) => normalize(a.name).compareTo(normalize(b.name)));
  }
  int total(Iterable<Product> list) =>
      list.fold(0, (sum, p) => sum + p.qty * p.cost);
  int units(Iterable<Product> list) => list.fold(0, (sum, p) => sum + p.qty);
  final missing = products.where((p) => p.cost == 0 && p.qty > 0).length;

  // Désignation, code-barres, quantité, prix unitaire, valeur.
  Widget cells(
    List<Widget> c, {
    PdfColor? color,
    double pad = 4,
    bool rule = true,
  }) => Container(
    padding: EdgeInsets.symmetric(horizontal: 6, vertical: pad),
    decoration: BoxDecoration(
      color: color,
      border: rule
          ? const Border(bottom: BorderSide(color: line, width: .5))
          : null,
    ),
    child: Row(
      children: [
        Expanded(child: c[0]),
        SizedBox(width: 8),
        SizedBox(width: 82, child: c[1]),
        SizedBox(width: 46, child: c[2]),
        SizedBox(width: 74, child: c[3]),
        SizedBox(width: 82, child: c[4]),
      ],
    ),
  );
  Widget right(String text, TextStyle s) =>
      Text(text, style: s, textAlign: TextAlign.right);

  final head = style(8, bold: true, color: PdfColors.white);
  Widget columns() => cells(
    [
      Text('Désignation', style: head),
      Text('Code-barres', style: head),
      right('Quantité', head),
      right('PU achat HT', head),
      right('Valeur HT', head),
    ],
    color: blue,
    pad: 6,
    rule: false,
  );

  Widget row(Product p) => cells([
    RichText(
      maxLines: 2,
      text: TextSpan(
        text: p.name,
        style: style(9),
        children: [
          if (p.brand.isNotEmpty)
            TextSpan(
              text: '  ${p.brand}',
              style: style(8, color: muted),
            ),
        ],
      ),
    ),
    Text(p.code, style: style(8, color: muted), maxLines: 1),
    right(number(p.qty), style(9)),
    right(p.cost == 0 ? 'À compléter' : money(p.cost), style(9)),
    right(money(p.cost * p.qty), style(9)),
  ], pad: 3.5);

  Widget summaryLine(String label, int refs, int count, int value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: line, width: .5)),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: style(9))),
        SizedBox(width: 70, child: right('${number(refs)} réf.', style(9))),
        SizedBox(
          width: 90,
          child: right(
            '${number(count)} unité${count > 1 ? 's' : ''}',
            style(9),
          ),
        ),
        SizedBox(width: 100, child: right(money(value), style(9, bold: true))),
      ],
    ),
  );

  final day = frenchDate(input.date);
  final printed = DateTime.now();
  final shop = input.shop;
  final doc = Document(
    title: 'Inventaire du stock au $day',
    author: shop.name.isEmpty ? null : shop.name,
    theme: ThemeData.withFont(base: regular, bold: strong),
  );
  doc.addPage(
    MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const EdgeInsets.fromLTRB(34, 34, 34, 28),
      // La limite par défaut est de 20 pages.
      maxPages: 5000,
      header: (context) => context.pageNumber == 1
          ? SizedBox()
          : Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(shop.name, style: style(8, color: muted)),
                    Text(
                      'Inventaire du stock au $day',
                      style: style(8, color: muted),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                columns(),
              ],
            ),
      footer: (context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Édité le ${frenchDate(printed)} à ${'${printed.hour}'.padLeft(2, '0')}:${'${printed.minute}'.padLeft(2, '0')}',
              style: style(8, color: muted),
            ),
            Text(
              'Page ${context.pageNumber} sur ${context.pagesCount}',
              style: style(8, color: muted),
            ),
          ],
        ),
      ),
      build: (context) => [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Inventaire du stock', style: style(22, bold: true)),
                  SizedBox(height: 4),
                  Text('Arrêté au $day', style: style(12, color: muted)),
                ],
              ),
            ),
            SizedBox(width: 20),
            SizedBox(
              width: 210,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (shop.name.isNotEmpty)
                    right(shop.name, style(12, bold: true)),
                  if (shop.address.isNotEmpty) ...[
                    SizedBox(height: 3),
                    right(shop.address, style(9, color: muted)),
                  ],
                  if (shop.siret.isNotEmpty) ...[
                    SizedBox(height: 3),
                    right('SIRET ${shop.siret}', style(9, color: muted)),
                  ],
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: pale,
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
          child: Row(
            children: [
              for (final (label, value) in [
                ('Références', number(products.length)),
                ('Unités en stock', number(units(products))),
                ('Valeur totale HT', money(total(products))),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: style(9, color: muted)),
                      SizedBox(height: 4),
                      Text(value, style: style(16, bold: true)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Valeur = quantité × prix d’achat unitaire hors taxes (HT). Archives exclues.'
          '${missing == 0 ? '' : ' Attention : prix d’achat manquant pour $missing référence${missing > 1 ? 's' : ''}, comptée${missing > 1 ? 's' : ''} à 0 €.'}',
          style: style(8, color: missing == 0 ? muted : PdfColors.red800),
        ),
        SizedBox(height: 14),
        columns(),
        for (final name in names) ...[
          // Le titre du rayon ne doit pas rester seul en bas de page.
          Inseparable(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
                  child: Text(
                    name,
                    style: style(10.5, bold: true, color: blue),
                  ),
                ),
                row(groups[name]!.first),
              ],
            ),
          ),
          for (final p in groups[name]!.skip(1)) row(p),
          cells(
            [
              Text('Sous-total $name', style: style(9, bold: true)),
              SizedBox(),
              right(number(units(groups[name]!)), style(9, bold: true)),
              SizedBox(),
              right(money(total(groups[name]!)), style(9, bold: true)),
            ],
            color: pale,
            rule: false,
          ),
        ],
        // Récapitulatif et signature restent ensemble sur une seule page.
        Inseparable(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 22),
              if (names.length <= 25) ...[
                Text('Récapitulatif par rayon', style: style(12, bold: true)),
                SizedBox(height: 6),
                for (final name in names)
                  summaryLine(
                    name,
                    groups[name]!.length,
                    units(groups[name]!),
                    total(groups[name]!),
                  ),
              ],
              Container(
                color: ink,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Valeur totale du stock HT',
                      style: style(11, bold: true, color: PdfColors.white),
                    ),
                    Text(
                      money(total(products)),
                      style: style(12, bold: true, color: PdfColors.white),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              Text('Inventaire certifié exact et sincère.', style: style(9.5)),
              SizedBox(height: 10),
              Row(
                children: [
                  for (final (label, width) in [
                    ('Fait à', 150.0),
                    ('Le', 90.0),
                    ('Nom et signature', 265.0),
                  ])
                    Container(
                      width: width,
                      height: 64,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        border: Border.all(color: line),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(4),
                        ),
                      ),
                      child: Text(label, style: style(8, color: muted)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}
