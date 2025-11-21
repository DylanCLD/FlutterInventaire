import 'package:flutter/material.dart';

class QuantityEditSheet extends StatefulWidget {
  final int initialQuantity;

  const QuantityEditSheet({
    super.key,
    required this.initialQuantity,
  });

  @override
  State<QuantityEditSheet> createState() => _QuantityEditSheetState();
}

class _QuantityEditSheetState extends State<QuantityEditSheet> {
  late int _qty;

  @override
  void initState() {
    super.initState();
    _qty = widget.initialQuantity;
  }

  void _change(int delta) {
    setState(() {
      _qty = (_qty + delta).clamp(0, 999999);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: 16 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Modifier la quantité",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // Ligne des boutons quantité
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // -10
              IconButton(
                onPressed: () => _change(-10),
                icon: const Text("-10",
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 4),

              // -1
              IconButton(
                onPressed: () => _change(-1),
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 16),

              // valeur
              Text(
                '$_qty',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(width: 16),

              // +1
              IconButton(
                onPressed: () => _change(1),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 4),

              // +10
              IconButton(
                onPressed: () => _change(10),
                icon: const Text("+10",
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Fermer"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop<int>(context, _qty),
                  child: const Text("Enregistrer"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
