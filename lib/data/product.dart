import 'package:diacritic/diacritic.dart';

typedef Json = Map<String, Object?>;

String normalize(String text) => removeDiacritics(text.trim().toLowerCase());
const maxQuantity = 999999;

String number(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]} ',
);

String money(int cents, {bool unit = true}) =>
    '${cents < 0 ? '−' : ''}${number(cents.abs() ~/ 100)},${(cents.abs() % 100).toString().padLeft(2, '0')}${unit ? ' €' : ''}';

int? parseMoney(String raw) {
  final value = raw.trim().replaceAll(RegExp('[   ]'), '').replaceAll(',', '.');
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

enum Stock {
  available('En stock'),
  low('Stock faible'),
  empty('Rupture');

  const Stock(this.label);
  final String label;
}

/// Rayons proposés par défaut. L'utilisateur peut en saisir d'autres.
const departments = [
  'Entretien',
  'Linge',
  'Hygiène et beauté',
  'Peinture et solvants',
  'Quincaillerie',
  'Bricolage et outillage',
  'Électricité',
  'Cuisine',
  'Maison',
  'Jardin',
  'Insecticides et nuisibles',
];

// Les noms sont enregistrés en base : ne pas les renommer.
enum Pack {
  box('Colis'),
  bottle('Bidon'),
  spray('Spray'),
  soap('Savon'),
  sponge('Éponge'),
  broom('Balai'),
  paper('Papier'),
  paint('Peinture'),
  brush('Pinceau'),
  glue('Colle'),
  tool('Outil'),
  screw('Visserie'),
  lock('Serrurerie'),
  bulb('Ampoule'),
  battery('Pile'),
  pan('Cuisine'),
  candle('Bougie'),
  plant('Jardin'),
  aerosol('Insecticide');

  const Pack(this.label);
  final String label;

  static final _words = [
    (
      aerosol,
      'insecticide|fourmi|mouche|moustique|cafard|raticide|souris|mite',
    ),
    (sponge, 'eponge|lavette|microfibre|serpilliere|tampon|chiffon|gratton'),
    (broom, 'balai|balayette|brosse wc|raclette|pelle'),
    (brush, 'pinceau|rouleau|spalter|brosse plate'),
    (paper, 'papier|essuie.tout|mouchoir|sacs? poubelle|aluminium|film'),
    (bulb, 'ampoule|lampe|led|e27|e14|gu10'),
    (battery, 'piles?|lr6|lr03|batterie|cr2032'),
    (glue, 'colle|mastic|silicone|joint|glue|adhesif|enduit'),
    (screw, 'vis|boulons?|ecrous?|clous?|chevilles?|rondelles?|pitons?'),
    (lock, 'cadenas|verrou|serrure|cylindre|charniere|poignee'),
    (candle, 'bougies?|photophore|encens'),
    (spray, 'spray|vitres?|degraissant|pulverisateur|pistolet'),
    (paint, 'peinture|lasure|vernis|laque|sous.couche'),
    (tool, 'marteau|tournevis|pince|cle|scie|cutter|metre|foret|perceuse'),
    (pan, 'poele|casserole|faitout|couteau|couvert|assiette|saladier|passoire'),
    (soap, r'savon|gel douche|shampo\w+|dentifrice|deodorant|creme'),
    (plant, 'terreau|engrais|graines?|arrosoir|pot de fleur|secateur'),
    (bottle, 'lessive|javel|vinaigre|liquide|nettoyant|acetone|white|alcool'),
  ].map((e) => (e.$1, RegExp('\\b(?:${e.$2})s?\\b'))).toList();

  static const _departments = {
    'Entretien': bottle,
    'Linge': bottle,
    'Hygiène et beauté': soap,
    'Peinture et solvants': paint,
    'Quincaillerie': screw,
    'Bricolage et outillage': tool,
    'Électricité': bulb,
    'Cuisine': pan,
    'Jardin': plant,
    'Insecticides et nuisibles': aerosol,
  };

  /// Illustration la plus proche du nom, sinon celle du rayon.
  static Pack guess(String name, String category) {
    final plain = normalize(name);
    for (final (pack, words) in _words) {
      if (words.hasMatch(plain)) return pack;
    }
    return _departments[category] ?? box;
  }
}

// All amounts are stored as integer cents, excluding VAT (HT). Category and archive state are independent.
class Product {
  Product({
    this.id = 0,
    required this.name,
    this.brand = '',
    this.category = 'Non classé',
    this.code = '',
    this.cost = 0,
    this.price = 0,
    this.qty = 0,
    this.note = '',
    this.description = '',
    this.archived = false,
    this.pack = Pack.box,
  });
  final int id, cost, price, qty;
  final String name, brand, category, code, note, description;
  final bool archived;
  final Pack pack;
  late final String searchKey = normalize('$name $brand $category $code');

  /// Le prix de vente est facultatif : 0 signifie « non renseigné ».
  int? get margin => price == 0 ? null : price - cost;
  Stock status(int threshold) => qty == 0
      ? Stock.empty
      : qty <= threshold
      ? Stock.low
      : Stock.available;

  Product withStock({int? id, int? qty, bool? archived}) => Product(
    id: id ?? this.id,
    qty: qty ?? this.qty,
    archived: archived ?? this.archived,
    name: name,
    brand: brand,
    category: category,
    code: code,
    cost: cost,
    price: price,
    note: note,
    description: description,
    pack: pack,
  );

  Json toMap() => {
    'name': name,
    'brand': brand,
    'category': category,
    'code': code,
    'cost': cost,
    'price': price,
    'qty': qty,
    'note': note,
    'description': description,
    'archived': archived,
    'pack': pack.name,
  };

  factory Product.read(int id, Json m) {
    final p = Product(
      id: id,
      name: m['name'] as String,
      brand: m['brand'] as String,
      category: m['category'] as String,
      code: m['code'] as String,
      cost: m['cost'] as int,
      price: m['price'] as int,
      qty: m['qty'] as int,
      description: m['description'] as String,
      note: m['note'] as String,
      archived: m['archived'] as bool,
      pack: Pack.values.asNameMap()[m['pack']] ?? Pack.box,
    );
    p.validate();
    return p;
  }

  void validate() {
    if (name.trim().isEmpty ||
        category.trim().isEmpty ||
        code != code.trim() ||
        qty < 0 ||
        qty > maxQuantity ||
        cost < 0 ||
        price < 0 ||
        cost > 999999999 ||
        price > 999999999) {
      throw const FormatException('Fiche produit invalide');
    }
  }
}

class Summary {
  int count = 0, units = 0, cost = 0, value = 0, low = 0, empty = 0;
  int margin = 0, unpriced = 0;
  void account(Product p, int threshold, int sign) {
    if (p.archived) return;
    count += sign;
    units += p.qty * sign;
    cost += p.qty * p.cost * sign;
    value += p.qty * p.price * sign;
    margin += p.qty * (p.margin ?? 0) * sign;
    if (p.cost == 0) unpriced += sign;
    if (p.status(threshold) == Stock.low) low += sign;
    if (p.qty == 0) empty += sign;
  }
}
