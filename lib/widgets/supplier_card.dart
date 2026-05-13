import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/supplier.dart';

class SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback? onTap;

  const SupplierCard({super.key, required this.supplier, this.onTap});

  Color _riskColor(String risk) => switch (risk) {
        'HIGH' => Colors.red,
        'MODERATE' => Colors.orange,
        'LOW' => Colors.green,
        _ => Colors.grey,
      };

  @override
  Widget build(BuildContext context) {
    final dateStr = supplier.lastScanDate == null
        ? '—'
        : DateFormat('MMM d, yyyy').format(supplier.lastScanDate!);
    final riskColor = _riskColor(supplier.riskLevel);

    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(
          supplier.supplierName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Total scans: ${supplier.totalScans}  ·  Adulterated: ${supplier.adulteratedPercent.toStringAsFixed(0)}%  ·  Last: $dateStr',
        ),
        trailing: Chip(
          label: Text(
            supplier.riskLevel,
            style: TextStyle(
              color: riskColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: riskColor.withValues(alpha: 0.1),
          side: BorderSide(color: riskColor.withValues(alpha: 0.4)),
        ),
      ),
    );
  }
}

