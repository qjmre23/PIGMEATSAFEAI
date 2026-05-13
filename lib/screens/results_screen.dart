import 'dart:io';

import 'package:flutter/material.dart';

import '../models/finding.dart';
import '../models/scan.dart';
import '../services/detection_api_service.dart';
import '../services/report_service.dart';
import '../widgets/decision_badge.dart';
import '../widgets/detection_overlay_painter.dart';
import '../widgets/shelf_life_indicator.dart';
import '../widgets/weather_card.dart';
import '../models/weather_data.dart';

class ResultsScreen extends StatefulWidget {
  final List<Scan> scans;

  const ResultsScreen({super.key, required this.scans});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Scan get _current => widget.scans[_currentIndex];

  Future<void> _generateReport() async {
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
      await ReportService().printReport(widget.scans);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Report error: $e')));
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.scans.length == 1
              ? 'Scan Result'
              : 'Results (${_currentIndex + 1} / ${widget.scans.length})',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Generate Report',
            onPressed: _generateReport,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Image carousel ────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.scans.length,
              onPageChanged: (i) => setState(() => _currentIndex = i),
              itemBuilder: (_, i) => _buildImageView(widget.scans[i]),
            ),
          ),

          // ── Page dots (only if multiple images) ───────────────────────
          if (widget.scans.length > 1) _buildPageDots(),

          const Divider(height: 1),

          // ── Result details ────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: _buildResultDetails(_current),
          ),

          // ── Model metrics footnote ────────────────────────────────────
          const Divider(height: 1),
          _buildMetricsBar(),
        ],
      ),
    );
  }

  Widget _buildResultDetails(Scan scan) {
    final decision = (scan.decision ?? 'HOLD').toUpperCase();
    final label = scan.verdict ?? 'unknown';
    final conf = scan.analysisConfidence ?? '';

    final llamaAvailable = (scan.llmExplanation ?? '').trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        DecisionBadge(decision: decision),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Classification: $label',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (conf.isNotEmpty) Text(conf),
              ],
            ),
          ),
        ),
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
                const Text('Transport', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Transport Risk: ${scan.transportRisk ?? 'UNKNOWN'}'),
                if ((scan.transportRiskNote ?? '').trim().isNotEmpty)
                  Text(
                    scan.transportRiskNote!,
                    style: TextStyle(color: Theme.of(context).colorScheme.outline),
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
                const Text('Supplier', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Supplier: ${scan.supplierName?.trim().isEmpty ?? true ? '—' : scan.supplierName}'),
                Text('Supplier Risk: ${scan.supplierRisk ?? 'UNKNOWN'}'),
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
                Text(
                  llamaAvailable ? 'AI Analysis (LLaMA 3.1)' : 'Expert System Analysis',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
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
                Text(f.observation, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(f.implication, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageView(Scan scan) {
    return Padding(
      padding: const EdgeInsets.all(8),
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
    );
  }

  Widget _buildPageDots() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(widget.scans.length, (i) {
          final active = i == _currentIndex;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 12 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: active
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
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
