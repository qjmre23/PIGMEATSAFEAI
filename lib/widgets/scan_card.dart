import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/scan.dart';

class ScanCard extends StatelessWidget {
  final Scan scan;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ScanCard({
    super.key,
    required this.scan,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('MMM d, yyyy\nhh:mm a').format(scan.timestamp);
    final detCount = scan.detections.length;
    final topLabel = detCount > 0
        ? scan.detections.first.className
        : 'No detections';
    final decision = (scan.decision ?? '').toUpperCase();
    final decisionColor = switch (decision) {
      'SELL' => Colors.green,
      'REJECT' => Colors.red,
      'HOLD' => Colors.orange,
      _ => Theme.of(context).colorScheme.outline,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Image.file(
                File(scan.processedImagePath),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateStr,
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.label_outline,
                          size: 13,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          topLabel,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '$detCount detection${detCount != 1 ? 's' : ''}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const Spacer(),
                      if (decision.isNotEmpty)
                        Text(
                          decision,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: decisionColor,
                              ),
                        ),
                    ],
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
