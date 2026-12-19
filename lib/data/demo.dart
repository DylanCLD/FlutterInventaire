import 'product.dart';

// Only used in a separate preview database when explicitly requested at build time.
List<Product> demoProducts() {
  const rows = [
    ('Lessive liquide 2 L', 'Maison Verte', 'Linge', 615, 48),
    ('Eau de Javel 2 L', 'La Croix', 'Entretien', 148, 36),
    ('Vinaigre ménager 14° 1 L', 'Starwax', 'Entretien', 162, 4),
    ('Nettoyant vitres spray 750 ml', 'Ajax', 'Entretien', 189, 22),
    ('Savon de Marseille 300 g', 'Marius Fabre', 'Hygiène et beauté', 245, 30),
    ('Éponges grattantes lot de 3', 'Spontex', 'Entretien', 132, 0),
    ('Balai coton 80 cm', 'Vileda', 'Entretien', 890, 7),
    ('Essuie-tout 4 rouleaux', 'Okay', 'Maison', 278, 18),
    (
      'Peinture murale blanc mat 2,5 L',
      'Dulux',
      'Peinture et solvants',
      2190,
      6,
    ),
    ('Pinceau plat 50 mm', 'Nespoli', 'Peinture et solvants', 215, 14),
    ('White spirit 1 L', 'Onyx', 'Peinture et solvants', 236, 3),
    ('Vis à bois 4×40 boîte de 100', 'Vynex', 'Quincaillerie', 345, 25),
    ('Cadenas laiton 40 mm', 'Master Lock', 'Quincaillerie', 560, 9),
    ('Marteau menuisier 25 mm', 'Stanley', 'Bricolage et outillage', 1025, 5),
    ('Colle universelle 125 ml', 'UHU', 'Bricolage et outillage', 298, 16),
    ('Ampoule LED E27 60 W', 'Philips', 'Électricité', 192, 40),
    ('Piles LR6 lot de 4', 'Duracell', 'Électricité', 345, 0),
    ('Poêle antiadhésive 28 cm', 'Tefal', 'Cuisine', 1480, 8),
    ('Bougies blanches lot de 10', 'Bolsius', 'Maison', 310, 12),
    ('Terreau universel 10 L', 'Algoflash', 'Jardin', 385, 11),
    (
      'Insecticide mouches et moustiques 400 ml',
      'Raid',
      'Insecticides et nuisibles',
      395,
      5,
    ),
  ];
  return [
    for (final (i, r) in rows.indexed)
      Product(
        name: r.$1,
        brand: r.$2,
        category: r.$3,
        cost: r.$4,
        // Marge d'exemple, arrondie aux dix centimes.
        price: (r.$4 * 1.6 / 10).round() * 10,
        qty: r.$5,
        pack: Pack.guess(r.$1, r.$3),
        code: '200000000${(i + 1).toString().padLeft(3, '0')}',
      ),
  ];
}
