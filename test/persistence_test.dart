import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventaire_app/data/inventory.dart';
import 'package:inventaire_app/data/product.dart';
import 'package:sembast/sembast_io.dart';

void main() {
  test(
    '5 000 fiches, écritures en rafale puis réouverture depuis le disque',
    () async {
      final temp = await Directory.systemTemp.createTemp('inventaire-test-');
      final path = '${temp.path}/inventory.db';
      final db = await databaseFactoryIo.openDatabase(path);
      addTearDown(() async {
        await databaseFactoryIo.deleteDatabase(path);
        await temp.delete();
      });
      final data = await Inventory.open(database: db);
      final rows = [
        for (int i = 1; i <= 5000; i++)
          Product(
            name: 'Article $i',
            qty: 10,
            cost: 120,
            price: 200,
            code: 'REF$i',
          ).toMap(),
      ];
      await data.restore(
        Backup.parse(
          jsonEncode({
            'version': 1,
            'products': rows,
            'history': [],
            'threshold': 5,
          }),
        ),
      );
      final p = data.byCode('REF4800')!;
      final revision = data.structure;
      await Future.wait([for (var i = 0; i < 100; i++) data.adjust(p.id, 1)]);
      expect(data.structure, revision);
      await db.close();
      final reopened = await Inventory.open(
        database: await databaseFactoryIo.openDatabase(path),
      );
      try {
        expect(reopened.byCode('REF4800')!.qty, 110);
        expect(reopened.summary.units, 50100);
        expect(reopened.summary.cost, 50100 * 120);
        expect(await reopened.history(), hasLength(100));
      } finally {
        await reopened.db.close();
      }
    },
  );
}
