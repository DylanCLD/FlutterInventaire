import 'package:flutter/material.dart';
import '../data/inventory.dart';
import '../ui.dart';

enum Section {
  products('Produits', LucideIcons.package),
  categories('Catégories', LucideIcons.layoutGrid),
  alerts('Alertes', LucideIcons.bell),
  archives('Archives', LucideIcons.archive),
  movements('Historique', LucideIcons.history),
  stats('Statistiques', LucideIcons.chartColumn),
  export('Import et export', LucideIcons.arrowLeftRight),
  settings('Paramètres', LucideIcons.settings);

  const Section(this.label, this.icon);
  final String label;
  final IconData icon;
  bool get catalog => this == products || this == alerts || this == archives;
}

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.current,
    required this.onSelect,
    required this.alerts,
    this.compact = false,
  });
  final Section current;
  final ValueChanged<Section> onSelect;
  final int alerts;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget item(Section section) {
      final selected = current == section;
      final color = selected ? blue : const Color(0xff46556e);
      final showCount = section == Section.alerts && alerts > 0;
      final icon = Icon(section.icon, color: color, size: 20);
      final child = Material(
        color: selected ? sky : Colors.transparent,
        borderRadius: radius(10),
        child: InkWell(
          borderRadius: radius(10),
          onTap: () => onSelect(section),
          child: Container(
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 14),
            alignment: Alignment.center,
            child: compact
                ? Badge(
                    isLabelVisible: showCount,
                    backgroundColor: red,
                    child: icon,
                  )
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          section.label,
                          style: txt(
                            14,
                            selected ? bold : FontWeight.w500,
                            color,
                          ),
                        ),
                      ),
                      if (showCount)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cream,
                            borderRadius: radius(9),
                          ),
                          child: Text(
                            alerts > 99 ? '99+' : '$alerts',
                            style: txt(12, bold, orange),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      );
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Semantics(
          selected: selected,
          child: compact
              ? Tooltip(message: section.label, child: child)
              : child,
        ),
      );
    }

    Widget heading(String text) => compact
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(14, 24, 0, 12),
            child: Text(
              text,
              style: txt(
                11,
                bold,
                const Color(0xff78859b),
              ).copyWith(letterSpacing: 1.2),
            ),
          );
    return Container(
      width: compact ? 76 : 228,
      decoration: const BoxDecoration(
        color: white,
        border: Border(right: BorderSide(color: line)),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 15),
              sliver: SliverList.list(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(compact ? 0 : 10, 26, 0, 16),
                    child: Row(
                      mainAxisAlignment: compact
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        const SizedBox.square(
                          dimension: 37,
                          child: CustomPaint(painter: _Logo()),
                        ),
                        if (!compact) ...[
                          const SizedBox(width: 11),
                          Text(
                            'Inventaire',
                            style: txt(22, bold).copyWith(letterSpacing: -.85),
                          ),
                        ],
                      ],
                    ),
                  ),
                  heading('GESTION'),
                  item(Section.products),
                  item(Section.categories),
                  item(Section.alerts),
                  item(Section.archives),
                  heading('ACTIVITÉ'),
                  item(Section.movements),
                  item(Section.stats),
                  item(Section.export),
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 10 : 15,
                  20,
                  compact ? 10 : 15,
                  18,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    item(Section.settings),
                    const Divider(),
                    const SizedBox(height: 18),
                    if (compact)
                      const Tooltip(
                        message: 'Stockage local',
                        child: Icon(LucideIcons.hardDrive, color: green),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Row(
                          children: [
                            const Badge(
                              backgroundColor: Color(0xff18b77e),
                              alignment: Alignment.bottomRight,
                              child: SymbolTile(
                                LucideIcons.hardDrive,
                                bg: pale,
                                color: muted,
                                size: 38,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Stockage local',
                                    style: txt(13, medium),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    isDemo
                                        ? 'Base de démo'
                                        : 'Sur cet appareil',
                                    style: txt(12, normal, muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends CustomPainter {
  const _Logo();
  @override
  void paint(Canvas canvas, Size size) {
    void face(List<Offset> points, Color color) {
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);
    }

    face(const [
      Offset(18.5, 0),
      Offset(35, 8.5),
      Offset(18.5, 17),
      Offset(2, 8.5),
    ], const Color(0xff508bff));
    face(const [
      Offset(1, 10.5),
      Offset(17.5, 19),
      Offset(17.5, 37),
      Offset(1, 28),
    ], blue);
    face(const [
      Offset(19.5, 19),
      Offset(36, 10.5),
      Offset(36, 28),
      Offset(19.5, 37),
    ], const Color(0xff163db2));
    face(const [
      Offset(8, 5.5),
      Offset(11, 4),
      Offset(28, 12.5),
      Offset(28, 19),
      Offset(25, 20.5),
      Offset(25, 14),
    ], const Color(0xffc7e0ff));
  }

  @override
  bool shouldRepaint(_Logo old) => false;
}
