import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventaire_app/data/catalogue.dart';
import 'package:inventaire_app/data/demo.dart';
import 'package:inventaire_app/data/inventory.dart';
import 'package:inventaire_app/data/product.dart';
import 'package:inventaire_app/data/report.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Uint8List> pdf(List<Product> products) async => inventoryPdf((
    products: products,
    shop: (
      name: defaultShopName,
      address: '12 rue de la République, 00000 Exemple',
      siret: '000 000 000 00000',
    ),
    date: DateTime(2026, 12, 31),
    withEmpty: true,
    regular: await rootBundle.load('assets/Inter-Regular.ttf'),
    bold: await rootBundle.load('assets/Inter-Bold.ttf'),
  ));

  test('PDF de démonstration et inventaire vide', () async {
    final bytes = await pdf(demoProducts());
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    // Conservé dans build/ pour un contrôle visuel.
    Directory('build').createSync();
    File('build/inventaire-test.pdf').writeAsBytesSync(bytes);
    expect(await pdf([]), isNotEmpty);
  });

  test(
    'PDF de 5 000 références, noms longs et 60 rayons',
    () async {
      final watch = Stopwatch()..start();
      final bytes = await pdf([
        for (var i = 0; i < 5000; i++)
          Product(
            name: 'Référence très détaillée avec un long nom numéro $i ' * 3,
            category: 'Rayon ${i % 60}',
            qty: i % 40,
            cost: i,
          ),
      ]);
      File('build/inventaire-5000.pdf').writeAsBytesSync(bytes);
      expect(watch.elapsed.inSeconds, lessThan(60));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('Catalogue : bornes, codes équivalents, codes inconnus', () async {
    final info = await catalogue.index;
    final starts = (info['starts'] as List).cast<int>();
    expect(info['count'], greaterThan(1000000));
    for (final code in [starts.first, starts[100], starts.last]) {
      expect(
        await catalogue.find('$code'.padLeft(13, '0')),
        isNotNull,
        reason: '$code',
      );
    }
    final wax = await catalogue.find('3365000210703');
    expect(wax!.name, contains('Vinaigre'));
    expect(await catalogue.find('03365000210703'), wax);
    expect(await catalogue.find('1'), isNull);
    expect(await catalogue.find('REF-12'), isNull);
    expect(await catalogue.find('00000000'), isNull);
    expect(await catalogue.find('99999999999999'), isNull);
    expect(Catalogue.validGtin('3365000210703'), isTrue);
    expect(Catalogue.validGtin('3365000210704'), isFalse);
    expect((info['categories'] as List).take(11), departments);
  });

  test('Rappels officiels', () async {
    await catalogue.loadRecalls();
    expect(catalogue.recalls.length, greaterThan(1000));
    final code = catalogue.recalls.keys.last;
    expect(catalogue.recall('$code'.padLeft(13, '0')), isNotNull);
    for (final r in catalogue.recalls.values) {
      DateTime.parse(r.date);
    }
    expect(catalogue.recall('REF-12'), isNull);
  });

  test('Commerce sauvegardé, ancienne sauvegarde et marge', () async {
    final data = await Inventory.open(
      database: await newDatabaseFactoryMemory().openDatabase('shop'),
    );
    addTearDown(data.db.close);
    expect(data.shop.name, 'Saint Roch Décoration');
    await data.setShop((name: 'A', address: 'B', siret: 'C'));
    final copy = Backup.parse(await data.backup());
    await data.setShop((name: 'Z', address: '', siret: ''));
    await data.restore(copy);
    expect(data.shop, (name: 'A', address: 'B', siret: 'C'));
    await data.restore(
      Backup.parse(
        '{"version":1,"threshold":5,"history":[],"products":[{"name":"Ancien",'
        '"brand":"","category":"Boissons","code":"","cost":100,"price":0,'
        '"qty":2,"note":"","description":"","archived":false,"pack":"cola"}]}',
      ),
    );
    expect(data.shop.name, 'A');
    await data.setShop((name: '', address: '', siret: ''));
    final reopened = await Inventory.open(database: data.db);
    expect(reopened.shop.name, isEmpty);
    expect(data.products.values.single.pack, Pack.box);
    expect(data.summary.cost, 200);
    expect(data.summary.margin, 0);
  });
}
