import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

/// Référence trouvée dans le catalogue embarqué.
typedef CatalogueEntry = ({
  String name,
  String brand,
  String category,
  String source,
  bool ecolabel,
});

/// Rappel officiel RappelConso pour un code-barres.
typedef Recall = ({String date, String label, String reason, String advice});

/// Catalogue hors ligne : fichiers triés par code-barres, découpés en blocs.
/// Seul le bloc utile est lu, la mémoire reste donc stable sur la tablette.
class Catalogue {
  Catalogue(this.bundle);
  final AssetBundle bundle;
  static const _dir = 'assets/catalogue';
  static const _sources = {
    'N': 'Nudger',
    'P': 'Open Products Facts',
    'B': 'Open Beauty Facts',
    'E': 'EU Ecolabel',
  };
  Map<int, Recall> recalls = const {};
  late final Future<Map<String, Object?>> index = _readIndex();

  /// Les EAN, UPC et GTIN-14 sont comparés par valeur : 0123 et 123 se valent.
  static int? gtin(String code) =>
      RegExp(r'^\d{8}$|^\d{12,14}$').hasMatch(code.trim())
      ? int.parse(code.trim())
      : null;

  static bool validGtin(String code) {
    if (gtin(code) == null) return false;
    var sum = 0;
    final digits = code.trim().split('').reversed.map(int.parse);
    for (final (i, d) in digits.indexed) {
      sum += i.isOdd ? d * 3 : d;
    }
    return sum % 10 == 0;
  }

  Future<String> _text(String file) async {
    final raw = await bundle.load('$_dir/$file');
    return utf8.decode(GZipDecoder().decodeBytes(Uint8List.sublistView(raw)));
  }

  Future<Map<String, Object?>> _readIndex() async =>
      jsonDecode(await _text('index.bin')) as Map<String, Object?>;

  Future<CatalogueEntry?> find(String code) async {
    final target = gtin(code);
    if (target == null) return null;
    final info = await index;
    final starts = (info['starts'] as List).cast<int>();
    var low = 0, high = starts.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      starts[mid] <= target ? low = mid + 1 : high = mid;
    }
    if (low == 0) return null;
    final block = await _text('${'${low - 1}'.padLeft(4, '0')}.bin');
    final key = '\n$target\t';
    final at = block.indexOf(key);
    if (at < 0) return null;
    final cells = block
        .substring(at + key.length, block.indexOf('\n', at + 1))
        .split('\t');
    return (
      name: cells[0],
      brand: cells[1],
      category: (info['categories'] as List)[int.parse(cells[2])] as String,
      source: _sources[cells[3][0]] ?? 'Catalogue',
      ecolabel: cells[3].endsWith('E'),
    );
  }

  Future<void> loadRecalls() async {
    final lines = const LineSplitter().convert(await _text('rappels.bin'));
    recalls = {
      for (final c in lines.map((l) => l.split('\t')))
        int.parse(c[0]): (date: c[1], label: c[2], reason: c[3], advice: c[4]),
    };
  }

  Recall? recall(String code) => recalls[gtin(code)];
}

final catalogue = Catalogue(rootBundle);
