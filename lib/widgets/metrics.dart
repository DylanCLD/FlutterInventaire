import 'package:flutter/material.dart';
import '../data/product.dart';
import '../ui.dart';

class Metrics extends StatelessWidget {
  const Metrics(
    this.s, {
    super.key,
    required this.onStock,
    required this.onValue,
    this.selected,
  });
  final Summary s;
  final Stock? selected;
  final ValueChanged<Stock?> onStock;
  final VoidCallback onValue;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final narrow =
          bounds.maxWidth < 790 || MediaQuery.sizeOf(context).height < 855;
      final tiny = bounds.maxWidth < 620;
      final gap = narrow ? 10.0 : 16.0;
      Widget card(
        String label,
        String value,
        IconData icon,
        Color fg,
        Color bg,
        VoidCallback action, {
        bool active = false,
      }) {
        final width = (bounds.maxWidth - gap * (tiny ? 1 : 3)) / (tiny ? 2 : 4);
        return SizedBox(
          width: width,
          child: Material(
            color: white,
            shape: RoundedRectangleBorder(
              borderRadius: radius(14),
              side: BorderSide(
                color: active ? blue : line,
                width: active ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: radius(14),
              onTap: action,
              child: Padding(
                padding: EdgeInsets.all(narrow ? 12 : 19),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: txt(
                                narrow ? 13 : 14,
                                FontWeight.w500,
                                muted,
                              ),
                            ),
                          ),
                          SizedBox(height: narrow ? 5 : 9),
                          SizedBox(
                            height: narrow ? 28 : 36,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value,
                                style: txt(narrow ? 23 : 29, bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    SymbolTile(
                      icon,
                      bg: bg,
                      color: fg,
                      size: narrow
                          ? 32
                          : width < 228
                          ? 38
                          : 46,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          card(
            'Références',
            number(s.count),
            LucideIcons.boxes,
            blue,
            sky,
            () => onStock(null),
          ),
          card(
            'Valeur du stock HT',
            money(s.cost),
            LucideIcons.wallet,
            const Color(0xff7451d9),
            const Color(0xfff1ecff),
            onValue,
          ),
          card(
            'Stock faible',
            number(s.low),
            LucideIcons.triangleAlert,
            const Color(0xffe6840d),
            cream,
            () => onStock(Stock.low),
            active: selected == Stock.low,
          ),
          card(
            'En rupture',
            number(s.empty),
            LucideIcons.packageX,
            const Color(0xffeb4056),
            pink,
            () => onStock(Stock.empty),
            active: selected == Stock.empty,
          ),
        ],
      );
    },
  );
}
