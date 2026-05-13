import 'package:flutter/material.dart';

class ShelfLifeIndicator extends StatelessWidget {
  final String shelfLifeLabel;

  const ShelfLifeIndicator({super.key, required this.shelfLifeLabel});

  Color _colorForLabel() {
    switch (shelfLifeLabel) {
      case '> 24 hours':
        return Colors.green;
      case '12–24 hours':
        return Colors.amber;
      case '6–12 hours':
        return Colors.orange;
      case '< 6 hours':
      case 'Expired / Unsafe':
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorForLabel();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.timer_outlined, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Estimated Shelf Life: $shelfLifeLabel',
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

