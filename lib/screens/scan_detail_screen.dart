import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/finding.dart';
import '../models/scan.dart';
import '../services/detection_api_service.dart';
import '../services/report_service.dart';
import '../widgets/detection_overlay_painter.dart';
import '../widgets/decision_badge.dart';
import '../widgets/shelf_life_indicator.dart';
import '../widgets/weather_card.dart';
import '../models/weather_data.dart';

class ScanDetailScreen extends StatefulWidget {
  final Scan scan;

  const ScanDetailScreen({super.key, required this.scan});

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen>
    with SingleTickerProviderStateMixin {
  // no-op

  Future<void> _generateReport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Generating PDF…'),
          ],
        ),
      ),
    );
    try {
      await ReportService().printReport([widget.scan]);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Report error: $e')));
    } finally {
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scan = widget.scan;
    final timeStr = DateFormat('MMM d, yyyy  •  hh:mm a').format(scan.timestamp);
    final decision = (scan.decision ?? 'HOLD').toUpperCase();
    final llamaAvailable = (scan.llmExplanation ?? '').trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Generate Report',
            onPressed: () => _generateReport(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Annotated image ────────────────────────────────────────────
          AspectRatio(
            aspectRatio: 1,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: 640,
                height: 640,
                child: Stack(
                  children: [
                    Image.file(
                      File(scan.processedImagePath),
                      width: 640,
                      height: 640,
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(child: Icon(Icons.broken_image, size: 64)),
                    ),
                    CustomPaint(
                      size: const Size(640, 640),
                      painter: DetectionOverlayPainter(detections: scan.detections),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Scan metadata ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.access_time_outlined,
                    size: 14,
                    color: Theme.of(context).colorScheme.outline),
                const SizedBox(width: 4),
                Text(timeStr, style: Theme.of(context).textTheme.bodySmall),
                const Spacer(),
                Chip(
                  label: Text(
                    '${scan.detections.length} detection'
                    '${scan.detections.length != 1 ? 's' : ''}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                DecisionBadge(decision: decision),
                const SizedBox(height: 8),
                WeatherCard(
                  weather: (scan.tempCelsius == null &&
                          scan.humidityPercent == null &&
                          (scan.weatherDescription == null ||
                              scan.weatherDescription!.trim().isEmpty))
                      ? null
                      : WeatherData(
                          tempCelsius: scan.tempCelsius,
                          humidityPercent: scan.humidityPercent,
                          description: scan.weatherDescription,
                          windSpeed: null,
                        ),
                  climateRisk: scan.climateRisk ?? 'UNKNOWN',
                ),
                const SizedBox(height: 8),
                ShelfLifeIndicator(shelfLifeLabel: scan.shelfLifeLabel ?? '—'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Transport',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('Transport Risk: ${scan.transportRisk ?? 'UNKNOWN'}'),
                        if ((scan.transportRiskNote ?? '').trim().isNotEmpty)
                          Text(
                            scan.transportRiskNote!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.outline),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('AI Analysis',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        if (llamaAvailable)
                          Text(scan.llmExplanation!.trim())
                        else
                          ...scan.findings.map(_buildFindingRow),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Model metrics footnote ─────────────────────────────────────
          const Divider(height: 1),
          _buildMetricsBar(),
        ],
      ),
    );
  }

  Widget _buildFindingRow(Finding f) {
    final (color, icon) = switch (f.severity.toLowerCase()) {
      'critical' => (Colors.red, Icons.error_outline),
      'warning' => (Colors.orange, Icons.warning_amber_outlined),
      'info' => (Colors.blueGrey, Icons.info_outline),
      'moderate' => (Colors.orange, Icons.warning_amber_outlined),
      _ => (Colors.blueGrey, Icons.info_outline),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.observation,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  f.implication,
                  style: TextStyle(color: Theme.of(context).colorScheme.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsBar() {
    const metrics = [
      ('Precision', DetectionApiService.metricPrecision),
      ('Recall',    DetectionApiService.metricRecall),
      ('mAP50',     DetectionApiService.metricMaP50),
      ('IoU',       DetectionApiService.metricIoU),
    ];
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 6, 12, 8 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Model Performance Metrics',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.5),
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: metrics.map((m) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(m.$2 * 100).toStringAsFixed(2)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    m.$1,
                    style: TextStyle(
                      fontSize: 9,
                      color: scheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
