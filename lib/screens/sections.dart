import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../data/catalogue.dart';
import '../data/inventory.dart';
import '../data/product.dart';
import '../data/report.dart';
import '../ui.dart';
import '../widgets/menu_lateral.dart';
import '../widgets/quantity_edit_sheet.dart';
import 'report_dialog.dart';

class Sections extends StatelessWidget {
  const Sections({
    super.key,
    required this.data,
    required this.section,
    required this.onCategory,
  });
  final Inventory data;
  final Section section;
  final ValueChanged<String> onCategory;

  Future<void> changeLimit(BuildContext context) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => QuantityEditSheet(
        title:
            'Stock faible de 1 jusqu’au seuil inclus. À zéro, le produit est en rupture.',
        initial: data.threshold,
        threshold: true,
      ),
    );
    if (result == null) return;
    try {
      await data.setThreshold(result);
    } catch (_) {
      if (context.mounted) toast(context, 'Seuil non enregistré.');
    }
  }

  Future<void> export(BuildContext context, bool csv) async {
    try {
      final content = csv ? '\ufeff${data.csv()}' : await data.backup();
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final result = await FilePicker.platform.saveFile(
        fileName: 'inventaire-$day.${csv ? 'csv' : 'json'}',
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if ((kIsWeb || result != null) && context.mounted) {
        toast(context, kIsWeb ? 'Téléchargement lancé' : 'Fichier exporté');
      }
    } catch (_) {
      if (context.mounted) {
        toast(context, 'Échec de l’export. Vérifie le stockage disponible.');
      }
    }
  }

  Future<void> exportPdf(BuildContext context) async {
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReportDialog(data),
    );
    if (done == true && context.mounted) toast(context, 'Inventaire PDF prêt');
  }

  Future<void> restoreFile(BuildContext context) async {
    try {
      final file = await FilePicker.platform.pickFiles(withData: true);
      if (file == null) return;
      final copy = Backup.parse(utf8.decode(file.files.single.bytes!));
      if (!context.mounted) return;
      if (await confirm(
        context,
        'Restaurer la sauvegarde ?',
        'Les ${data.products.length} fiches actuelles et leur historique seront remplacés par les ${copy.products.length} fiches du fichier et leur historique.',
        'Remplacer',
      )) {
        await data.restore(copy);
        if (context.mounted) toast(context, 'Sauvegarde restaurée');
      }
    } catch (_) {
      if (context.mounted) {
        toast(
          context,
          'Restauration impossible. Utilise une sauvegarde JSON de cette application.',
        );
      }
    }
  }

  Widget entry(
    IconData icon,
    String name,
    String hint, {
    String? value,
    VoidCallback? tap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: line),
        borderRadius: radius(),
      ),
      child: InkWell(
        onTap: tap,
        borderRadius: radius(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SymbolTile(icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: txt(15, medium)),
                    const SizedBox(height: 4),
                    Text(hint, style: txt(13, normal, muted)),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: Text(
                    value,
                    style: txt(16, bold),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
              if (tap != null)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(LucideIcons.chevronRight, size: 18),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = data.summary;
    switch (section) {
      case Section.movements:
        return FutureBuilder(
          future: data.history(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Historique indisponible'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final events = snapshot.requireData;
            if (events.isEmpty) {
              return const Center(child: Text('Aucun mouvement enregistré.'));
            }
            return ListView.builder(
              itemCount: events.length + 1,
              itemBuilder: (context, i) {
                if (i == events.length) {
                  return events.length < 500
                      ? const SizedBox.shrink()
                      : const Center(
                          child: Text(
                            'Les 500 derniers mouvements sont affichés.',
                          ),
                        );
                }
                final e = events[i];
                final date = DateTime.fromMillisecondsSinceEpoch(
                  e['date'] as int,
                );
                final local = MaterialLocalizations.of(context);
                return entry(
                  LucideIcons.history,
                  e['name'] as String,
                  "${e['action']} · ${local.formatShortDate(date)} · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date))}",
                  value: "${e['from'] ?? '—'} → ${e['to'] ?? '—'}",
                );
              },
            );
          },
        );
      case Section.categories:
        final groups = <String, Summary>{};
        for (final p in data.products.values.where((p) => !p.archived)) {
          (groups[p.category] ??= Summary()).account(p, data.threshold, 1);
        }
        final names = groups.keys.toList()..sort();
        if (names.isEmpty) {
          return const Center(
            child: Text('Crée une catégorie depuis une fiche produit.'),
          );
        }
        return ListView.builder(
          itemCount: names.length,
          itemBuilder: (context, i) {
            final name = names[i], g = groups[name]!;
            return entry(
              LucideIcons.layers,
              name,
              '${g.count} réf. · ${number(g.units)} unités',
              value: money(g.cost),
              tap: () => onCategory(name),
            );
          },
        );
      case Section.stats:
        final total = s.count == 0 ? 1 : s.count;
        return ListView(
          children: [
            entry(
              LucideIcons.boxes,
              'Stock actuel',
              '${s.count} références hors archives',
              value: '${number(s.units)} unités',
            ),
            entry(
              LucideIcons.wallet,
              'Valeur du stock HT',
              'Quantités × prix d’achat HT',
              value: money(s.cost),
            ),
            entry(
              LucideIcons.tag,
              'Valeur à la vente HT',
              'Quantités × prix de vente HT, quand il est renseigné',
              value: money(s.value),
            ),
            entry(
              LucideIcons.trendingUp,
              'Marge potentielle HT',
              'Produits avec un prix de vente',
              value: money(s.margin),
            ),
            Container(
              decoration: panel(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  for (final (status, n, color) in [
                    (Stock.available, s.count - s.low - s.empty, green),
                    (Stock.low, s.low, orange),
                    (Stock.empty, s.empty, red),
                  ]) ...[
                    Row(
                      children: [
                        StatusBadge(status),
                        const Spacer(),
                        Text('$n réf.', style: txt(14, medium)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: n / total,
                      minHeight: 9,
                      color: color,
                      backgroundColor: pale,
                      borderRadius: radius(),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ],
        );
      case Section.export:
        return ListView(
          children: [
            entry(
              LucideIcons.fileText,
              'Inventaire PDF',
              'Quantités, prix d’achat HT et valeur du stock par rayon. À enregistrer ou imprimer.',
              tap: () => exportPdf(context),
            ),
            entry(
              LucideIcons.download,
              'Créer une sauvegarde',
              'Produits, archives, historique et seuil d’alerte au format JSON.',
              tap: () => export(context, false),
            ),
            entry(
              LucideIcons.upload,
              'Restaurer une sauvegarde',
              'Choisir un fichier JSON. Une confirmation sera demandée avant le remplacement.',
              tap: () => restoreFile(context),
            ),
            entry(
              LucideIcons.fileSpreadsheet,
              'Exporter en CSV',
              'Toutes les fiches, archives comprises. Pour tableur.',
              tap: () => export(context, true),
            ),
          ],
        );
      case Section.settings:
        return ListView(
          children: [
            entry(
              LucideIcons.store,
              'Mon commerce',
              data.shop.name.isEmpty
                  ? 'Nom, adresse et SIRET affichés sur l’inventaire PDF'
                  : data.shop.name,
              tap: () => showDialog<void>(
                context: context,
                builder: (_) => ShopDialog(data),
              ),
            ),
            entry(
              LucideIcons.bell,
              'Seuil de stock faible',
              'Nombre d’unités par référence',
              value: '${data.threshold}',
              tap: () => changeLimit(context),
            ),
            entry(
              LucideIcons.hardDrive,
              'Stockage local',
              kIsWeb
                  ? 'Les données sont conservées dans ce navigateur pour cette adresse. Crée une sauvegarde avant d’effacer les données du site.'
                  : 'Les données restent sur cet appareil. Crée une sauvegarde avant de désinstaller l’application.',
            ),
            FutureBuilder(
              future: catalogue.index,
              builder: (context, snapshot) {
                final info = snapshot.data;
                return entry(
                  LucideIcons.scanBarcode,
                  'Catalogue hors ligne',
                  info == null
                      ? 'Catalogue indisponible'
                      : 'Données du ${frenchDate(DateTime.parse(info['date'] as String))}. Nudger, Open Products Facts, Open Beauty Facts, EU Ecolabel et RappelConso.',
                  value: info == null
                      ? null
                      : '${number(info['count'] as int)} réf.',
                );
              },
            ),
            entry(
              LucideIcons.info,
              'Inventaire 1.2.1',
              isDemo ? 'Données de démonstration' : 'Version locale',
              tap: () => showLicensePage(
                context: context,
                applicationName: 'Inventaire',
                applicationVersion: '1.2.1',
              ),
            ),
          ],
        );
      default:
        throw StateError('Section inattendue');
    }
  }
}
