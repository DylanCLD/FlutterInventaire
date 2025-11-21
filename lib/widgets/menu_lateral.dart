import 'package:flutter/material.dart';

/// Les différentes sections de l'app.
enum AppSection {
  inventaire,
  archives,      // 🔹 ajouté
  facture,       // 🔹 ajouté
  logs,
  statistiques,
  alertes,
  categories,
  export,
  parametres,
  compte,
}

/// Menu latéral rétractable (Drawer).
/// - [currentSection] : onglet actif (surligné)
/// - [onSelect] : callback quand on clique sur un onglet
class MenuLateral extends StatelessWidget {
  const MenuLateral({
    super.key,
    required this.currentSection,
    required this.onSelect,
  });

  final AppSection currentSection;
  final ValueChanged<AppSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.indigo),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                '📦 Mon Inventaire',
                style: TextStyle(color: Colors.white, fontSize: 22),
              ),
            ),
          ),
          _item(context, Icons.inventory, "Inventaire", AppSection.inventaire),
          _item(context, Icons.archive_outlined, "Archives", AppSection.archives), // 🔹 ajouté
          _item(context, Icons.account_balance_outlined, "Facture", AppSection.facture), // 🔹 ajouté
          _item(context, Icons.history, "Logs (Historique)", AppSection.logs),
          _item(context, Icons.bar_chart, "Statistiques", AppSection.statistiques),
          _item(context, Icons.warning, "Alertes (Stock bas)", AppSection.alertes),
          _item(context, Icons.category, "Catégories", AppSection.categories),
          _item(context, Icons.upload_file, "Export", AppSection.export),
          _item(context, Icons.settings, "Paramètres", AppSection.parametres),
          _item(context, Icons.account_circle, "Compte", AppSection.compte),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    AppSection section,
  ) {
    final bool selected = section == currentSection;
    return ListTile(
      selected: selected,
      selectedTileColor: Colors.indigo.withOpacity(0.08),
      leading: Icon(icon, color: selected ? Colors.indigo : Colors.grey[800]),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? Colors.indigo[900] : null,
        ),
      ),
      onTap: () {
        Navigator.pop(context); // referme le Drawer
        onSelect(section);
      },
    );
  }
}
