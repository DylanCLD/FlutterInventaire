import 'package:flutter_test/flutter_test.dart';
import 'package:inventaire_app/data/product.dart';
import 'package:inventaire_app/data/inventory.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  late Inventory data;
  setUp(() async {
    final db = await newDatabaseFactoryMemory().openDatabase('test');
    data = await Inventory.open(database: db);
    await data.save(
      Product(
        name: 'Café "noir"; moulu',
        category: 'Épicerie',
        code: '001',
        qty: 5,
        cost: 130,
        price: 200,
      ),
    );
  });
  tearDown(() async => data.db.close());
  test('Centimes, saisies françaises et marge négative', () {
    expect(parseMoney('1,2'), 120);
    expect(parseMoney('0.06'), 6);
    expect(parseMoney('abc'), isNull);
    expect(parseMoney('1.234'), isNull);
    expect(parseMoney('-1'), isNull);
    expect(money(-5), '−0,05 €');
    expect(parseMoney(money(160234, unit: false)), 160234);
  });
  test('Mises à jour rapides sans perte et réouverture', () async {
    final p = data.byCode('001')!;
    expect(p.searchKey, contains('cafe'));
    expect(data.summary.low, 1);
    await Future.wait([for (int i = 0; i < 60; i++) data.adjust(p.id, 1)]);
    expect(data.summary.low, 0);
    expect(data.summary.cost, 65 * 130);
    expect(data.summary.units, 65);
    await expectLater(data.save(p, previous: p), throwsFormatException);
    final reopened = await Inventory.open(database: data.db);
    expect(reopened.byCode('001')!.qty, 65);
    expect(await reopened.history(), hasLength(61));
    await Future.wait([for (int i = 0; i < 70; i++) reopened.adjust(p.id, -1)]);
    expect(reopened.summary.empty, 1);
    expect(reopened.summary.units, 0);
  });
  test(
    'Archivage indépendant des catégories, codes uniques et restauration',
    () async {
      final p = data.byCode('001')!;
      await data.save(p.withStock(archived: true), previous: p);
      expect(data.summary.count, 0);
      await expectLater(
        data.save(Product(name: 'doublon', code: '001')),
        throwsFormatException,
      );
      final a = data.byCode('001')!;
      await data.save(a.withStock(archived: false), previous: a);
      await data.setThreshold(3);
      expect(data.summary.low, 0);
      expect(data.csv(), contains('"Café ""noir""; moulu"'));
      final copy = Backup.parse(await data.backup());
      await data.remove(data.byCode('001')!);
      expect(data.products, isEmpty);
      await data.restore(copy);
      expect(data.byCode('001')!.category, 'Épicerie');
      expect(data.threshold, 3);
      expect(await data.history(), hasLength(3));
      expect(() => Backup.parse('{}'), throwsA(anything));
    },
  );
}
