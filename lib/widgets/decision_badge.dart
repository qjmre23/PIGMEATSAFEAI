import 'package:flutter/material.dart';

class DecisionBadge extends StatelessWidget {
  final String decision; // SELL | HOLD | REJECT

  const DecisionBadge({super.key, required this.decision});

  @override
  Widget build(BuildContext context) {
    final upper = decision.toUpperCase();
    final (bg, fg, icon, subtitle) = switch (upper) {
      'SELL' => (
          Colors.green.shade700,
          Colors.white,
          Icons.check_circle_outline,
          'Meat appears safe for sale under current conditions.'
        ),
      'REJECT' => (
          Colors.red.shade700,
          Colors.white,
          Icons.cancel_outlined,
          'Meat should not be sold. Dispose of safely.'
        ),
      _ => (
          Colors.amber.shade700,
          Colors.black,
          Icons.warning_amber_outlined,
          'Further inspection recommended before selling.'
        ),
    };

    return Card(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    upper,
                    style: TextStyle(
                      color: fg,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: fg.withValues(alpha: 0.9), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

