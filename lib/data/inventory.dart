import 'dart:convert';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:sembast/sembast.dart';
import 'open_native.dart' if (dart.library.js_interop) 'open_web.dart';
import 'demo.dart';
import 'product.dart';

const isDemo = bool.fromEnvironment('DEMO');
final _items = intMapStoreFactory.store('products');
final _events = intMapStoreFactory.store('events');
final _settings = StoreRef<String, Object?>.main();

/// Coordonnées imprimées en tête de l'inventaire PDF.
typedef Shop = ({String name, String address, String siret});
Shop _shop(Object? raw) {
  final m = raw is Map ? raw : const {};
  return (
    name: '${m['name'] ?? ''}',
    address: '${m['address'] ?? ''}',
    siret: '${m['siret'] ?? ''}',
  );
}

Json _shopMap(Shop s) => {
  'name': s.name,
  'address': s.address,
  'siret': s.siret,
};

class Inventory extends ChangeNotifier {
  Inventory._(this.db);
  final Database db;
  final products = <int, Product>{};
  final _codes = <String, int>{};
  Summary summary = Summary();
  int threshold = 5;
  int structure = 0;
  Shop shop = _shop(null);
  List<String> categories = const [];

  /// Rayons proposés dans une fiche : ceux de la droguerie puis les rayons créés.
  List<String> get suggestions => {...departments, ...categories}.toList();
  Future<void> _tail = Future.value();

  static Future<Inventory> open({
    Database? database,
    bool demo = isDemo,
  }) async {
    final db =
        database ??
        await openDatabase(demo ? 'preview-droguerie' : 'inventory');
    final inv = Inventory._(db);
    if (demo && await _settings.record('initialized').get(db) == null) {
      await db.transaction((tx) async {
        for (final p in demoProducts()) {
          await _items.add(tx, p.toMap());
          await inv._log(tx, null, p);
        }
        await _settings.record('shop').put(tx, {
          'name': 'Droguerie du Centre',
          'address': '12 rue de la République, 00000 Exemple',
          'siret': '',
        });
        await _settings.record('initialized').put(tx, true);
      });
    }
    await inv._load();
    return inv;
  }

  Future<void> _load() async {
    threshold = await _settings.record('threshold').get(db) as int? ?? 5;
    shop = _shop(await _settings.record('shop').get(db));
    final records = await _items.find(
      db,
      finder: Finder(sortOrders: [SortOrder(Field.key)]),
    );
    products.clear();
    _codes.clear();
    summary = Summary();
    for (final r in records) {
      final p = Product.read(r.key, r.value);
      products[p.id] = p;
      if (p.code.isNotEmpty) _codes[p.code] = p.id;
      summary.account(p, threshold, 1);
    }
    _index();
  }

  void _index() {
    structure++;
    categories = products.values.map((p) => p.category).toSet().toList()
      ..sort();
  }

  Product? byCode(String code) => products[_codes[code.trim()]];

  // Serialize actions, including the read part of a relative stock change.
  // An unsuccessful write must not block later actions or change the display.
  Future<void> _queue(Future<void> Function() task) {
    final done = _tail.then((_) => task());
    _tail = done.catchError((Object _) {});
    return done;
  }

  Future<void> adjust(int id, int delta) => _queue(() async {
    final current = products[id];
    if (current == null || current.archived) return;
    final next = current.qty + delta;
    if (next < 0 || next > maxQuantity) return;
    await _write(current, current.withStock(qty: next));
  });

  Future<void> save(Product p, {Product? previous}) => _queue(() async {
    if (p.id != 0 &&
        (previous == null || !identical(products[p.id], previous))) {
      throw const FormatException(
        'Le stock a changé. Rouvre la fiche pour la mettre à jour.',
      );
    }
    await _write(previous, p);
  });

  Future<void> remove(Product p) => _queue(() async {
    if (!identical(products[p.id], p)) {
      throw const FormatException('La fiche a changé.');
    }
    await _write(p, null);
  });

  Future<void> _write(Product? before, Product? after) async {
    after?.validate();
    if (after != null && after.code.isNotEmpty) {
      final other = byCode(after.code);
      if (other != null && other.id != after.id) {
        throw FormatException('Code déjà utilisé par ${other.name}.');
      }
    }
    final saved = await db.transaction((tx) async {
      final int id;
      if (after == null) {
        id = before!.id;
        await _items.record(id).delete(tx);
      } else if (before == null) {
        id = await _items.add(tx, after.toMap());
      } else {
        id = before.id;
        await _items.record(id).put(tx, after.toMap());
      }
      await _log(tx, before, after);
      return after?.withStock(id: id);
    });
    if (before != null) {
      summary.account(before, threshold, -1);
      _codes.remove(before.code);
      if (saved == null) products.remove(before.id);
    }
    if (saved != null) {
      products[saved.id] = saved;
      if (saved.code.isNotEmpty) _codes[saved.code] = saved.id;
      summary.account(saved, threshold, 1);
    }
    if (before == null ||
        saved == null ||
        before.name != saved.name ||
        before.brand != saved.brand ||
        before.code != saved.code ||
        before.category != saved.category ||
        before.archived != saved.archived ||
        before.price != saved.price ||
        before.cost != saved.cost) {
      _index();
    }
    notifyListeners();
  }

  Future<int> _log(Transaction tx, Product? before, Product? after) {
    final action = before == null
        ? 'Ajout'
        : after == null
        ? 'Suppression'
        : before.archived != after.archived
        ? (after.archived ? 'Archivage' : 'Restauration')
        : before.qty != after.qty
        ? (after.qty > before.qty ? 'Entrée' : 'Sortie')
        : 'Modification';
    return _events.add(tx, {
      'date': DateTime.now().millisecondsSinceEpoch,
      'name': (after ?? before!).name,
      'action': action,
      'from': before?.qty,
      'to': after?.qty,
    });
  }

  Future<List<Json>> history({int? limit = 500}) async {
    final records = await _events.find(
      db,
      finder: Finder(sortOrders: [SortOrder(Field.key, false)], limit: limit),
    );
    return records.map((r) => r.value).toList();
  }

  Future<void> setThreshold(int value) => _queue(() async {
    if (value < 0 || value > maxQuantity) {
      throw const FormatException('Seuil incorrect.');
    }
    await _settings.record('threshold').put(db, value);
    threshold = value;
    summary = Summary();
    for (final p in products.values) {
      summary.account(p, value, 1);
    }
    notifyListeners();
  });

  Future<void> setShop(Shop value) => _queue(() async {
    await _settings.record('shop').put(db, _shopMap(value));
    shop = value;
    notifyListeners();
  });

  Future<String> backup() async {
    await _tail;
    return jsonEncode({
      'version': 1,
      'threshold': threshold,
      'shop': _shopMap(shop),
      'products': products.values.map((p) => p.toMap()).toList(),
      'history': (await history(limit: null)).reversed.toList(),
    });
  }

  Future<void> restore(Backup copy) => _queue(() async {
    await db.transaction((tx) async {
      await _items.delete(tx);
      await _events.delete(tx);
      for (final p in copy.products) {
        await _items.add(tx, p.toMap());
      }
      for (final e in copy.events) {
        await _events.add(tx, e);
      }
      await _settings.record('threshold').put(tx, copy.threshold);
      // Les sauvegardes plus anciennes ne contiennent pas le commerce.
      if (copy.shop case final value?) {
        await _settings.record('shop').put(tx, _shopMap(value));
      }
    });
    await _load();
    notifyListeners();
  });

  String csv() {
    String cell(Object value) {
      var text = value.toString().replaceAll('"', '""');
      if (RegExp(r'^\s*[=+@-]').hasMatch(text)) text = "'$text";
      return '"$text"';
    }

    return [
      'Produit;Marque;Catégorie;Code-barres;Achat HT (€);Vente HT (€);Quantité;Statut;Description;Note',
      for (final p in products.values)
        [
          p.name,
          p.brand,
          p.category,
          p.code,
          money(p.cost, unit: false).replaceAll(' ', ''),
          money(p.price, unit: false).replaceAll(' ', ''),
          p.qty,
          p.archived ? 'Archivé' : p.status(threshold).label,
          p.description,
          p.note,
        ].map(cell).join(';'),
    ].join('\r\n');
  }
}

class Backup {
  Backup._(this.products, this.threshold, this.events, this.shop);
  final List<Product> products;
  final int threshold;
  final List<Json> events;
  final Shop? shop;

  static Backup parse(String source) {
    final data = jsonDecode(source) as Json;
    final threshold = data['threshold'] as int;
    if (data['version'] != 1 || threshold < 0 || threshold > maxQuantity) {
      throw const FormatException();
    }
    final codes = <String>{};
    final items = <Product>[];
    for (final m in data['products'] as List) {
      final p = Product.read(0, m as Json);
      if (p.code.isNotEmpty && !codes.add(p.code)) {
        throw const FormatException();
      }
      items.add(p);
    }
    final events = (data['history'] as List).cast<Json>().toList();
    for (final e in events) {
      if (e['name'] is! String ||
          e['action'] is! String ||
          e['from'] is! int? ||
          e['to'] is! int?) {
        throw const FormatException();
      }
      DateTime.fromMillisecondsSinceEpoch(e['date'] as int);
    }
    return Backup._(
      items,
      threshold,
      events,
      data['shop'] == null ? null : _shop(data['shop']),
    );
  }
}
