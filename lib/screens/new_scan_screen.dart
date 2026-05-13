import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';

import '../models/scan.dart';
import '../models/detection.dart';
import '../providers/scan_provider.dart';
import '../services/api_service.dart';
import '../services/image_service.dart';
import '../services/location_service.dart';
import 'results_screen.dart';

class NewScanScreen extends StatefulWidget {
  const NewScanScreen({super.key});

  @override
  State<NewScanScreen> createState() => _NewScanScreenState();
}

class _NewScanScreenState extends State<NewScanScreen> {
  final _picker = ImagePicker();
  final List<XFile> _selected = [];
  bool _isScanning = false;
  int _scanProgress = 0;
  String _statusMsg = '';

  static const int _maxImages = 10;

  // Location (optional)
  final _locationService = LocationService();
  Position? _position;

  // Transport + supplier (optional)
  final _transportHoursCtrl = TextEditingController();
  bool _transportCooling = false;
  String _transportType = 'Unknown';
  final _transportNotesCtrl = TextEditingController();

  final _supplierNameCtrl = TextEditingController();
  final _supplierIdCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      final pos = await _locationService.getCurrentLocation();
      if (mounted) setState(() => _position = pos);
    } catch (_) {
      // best-effort; scanning must still work
    }
  }

  @override
  void dispose() {
    _transportHoursCtrl.dispose();
    _transportNotesCtrl.dispose();
    _supplierNameCtrl.dispose();
    _supplierIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final remaining = _maxImages - _selected.length;
    if (remaining <= 0) return;
    final files = await _picker.pickMultiImage(limit: remaining);
    if (files.isNotEmpty) {
      setState(() => _selected.addAll(files));
    }
  }

  Future<void> _takePhoto() async {
    if (_selected.length >= _maxImages) return;
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file != null) setState(() => _selected.add(file));
  }

  void _removeImage(int index) => setState(() => _selected.removeAt(index));

  Future<void> _runScan() async {
    if (_selected.isEmpty || _isScanning) return;

    setState(() {
      _isScanning = true;
      _scanProgress = 0;
      _statusMsg = 'Preparing images…';
    });

    final api = ApiService();
    final imgSvc = ImageService();
    final provider = context.read<ScanProvider>();
    final results = <Scan>[];

    try {
      // Copy all selected images to app-internal storage first.
      final origPaths = <String>[];
      for (int i = 0; i < _selected.length; i++) {
        setState(
          () => _statusMsg = 'Copying image ${i + 1} / ${_selected.length}…',
        );
        origPaths.add(await imgSvc.copyToAppStorage(_selected[i].path));
      }

      setState(() => _statusMsg = 'Analyzing…');

      final transportHours = double.tryParse(_transportHoursCtrl.text.trim());

      for (int i = 0; i < origPaths.length; i++) {
        setState(() {
          _scanProgress = i + 1;
          _statusMsg = 'Scanning $_scanProgress / ${origPaths.length}…';
        });

        final res = await api.submitScan(
          imagePath: origPaths[i],
          lat: _position?.latitude,
          lon: _position?.longitude,
          transportHours: transportHours,
          transportCooling: _transportCooling,
          transportType: _transportType,
          transportNotes: _transportNotesCtrl.text.trim(),
          supplierName: _supplierNameCtrl.text.trim().isEmpty
              ? null
              : _supplierNameCtrl.text.trim(),
          supplierId:
              _supplierIdCtrl.text.trim().isEmpty ? null : _supplierIdCtrl.text.trim(),
        );

        // Map /predict result into local Scan model (for history + PDF).
        final bbox = res.bbox;
        final dets = <Detection>[];
        if (bbox != null && bbox.length == 4) {
          final x1 = bbox[0];
          final y1 = bbox[1];
          final x2 = bbox[2];
          final y2 = bbox[3];
          dets.add(
            Detection(
              classIndex: res.label == 'fresh_meat' ? 0 : 1,
              className: res.label,
              confidence: res.confidence,
              x: (x1 / 640.0).clamp(0.0, 1.0),
              y: (y1 / 640.0).clamp(0.0, 1.0),
              width: ((x2 - x1) / 640.0).clamp(0.0, 1.0),
              height: ((y2 - y1) / 640.0).clamp(0.0, 1.0),
            ),
          );
        }
        results.add(
          await provider.addScan(
            Scan(
              originalImagePath: origPaths[i],
              processedImagePath: origPaths[i],
              timestamp: DateTime.now(),
              detections: dets,
              findings: res.findings,
              verdict: res.label,
              analysisConfidence: '${(res.confidence * 100).toStringAsFixed(1)}%',
              lat: _position?.latitude,
              lon: _position?.longitude,
              tempCelsius: res.weather?.tempCelsius,
              humidityPercent: res.weather?.humidityPercent,
              weatherDescription: res.weather?.description,
              climateRisk: res.climateRisk,
              transportHours: transportHours,
              transportCooling: _transportCooling,
              transportType: _transportType,
              transportNotes: _transportNotesCtrl.text.trim(),
              transportRisk: res.transportRisk,
              transportRiskNote: res.transportRiskNote,
              supplierName: _supplierNameCtrl.text.trim().isEmpty
                  ? null
                  : _supplierNameCtrl.text.trim(),
              supplierId: _supplierIdCtrl.text.trim().isEmpty
                  ? null
                  : _supplierIdCtrl.text.trim(),
              supplierRisk: res.supplierRisk,
              shelfLifeHours: res.shelfLifeHours,
              shelfLifeLabel: res.shelfLifeLabel,
              decision: res.decision,
              llmExplanation: res.llmExplanation,
              // Store bbox inside notes field? (kept in UI as transient)
            ),
          ),
        );
      }

      if (mounted) {
        setState(() => _selected.clear());
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ResultsScreen(scans: results)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Scan failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canScan = _selected.isNotEmpty && !_isScanning;
    final canAdd = _selected.length < _maxImages && !_isScanning;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDetailsForm(theme),
          const SizedBox(height: 8),
          // ── Image grid ────────────────────────────────────────────────
          Expanded(
            child: _selected.isEmpty
                ? _buildEmptyState(theme)
                : _buildImageGrid(),
          ),

          const SizedBox(height: 10),

          // ── Controls ──────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: canAdd ? _pickFromGallery : null,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_library_outlined, size: 18),
                      SizedBox(width: 6),
                      Text('Gallery'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: canAdd ? _takePhoto : null,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_outlined, size: 18),
                      SizedBox(width: 6),
                      Text('Camera'),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ── Scan button / progress ────────────────────────────────────
          if (_isScanning) ...[
            LinearProgressIndicator(
              value: _scanProgress == 0
                  ? null
                  : _scanProgress / _selected.length,
            ),
            const SizedBox(height: 6),
            Text(
              _statusMsg,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
          ],
          FilledButton.icon(
            onPressed: canScan ? _runScan : null,
            icon: _isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.search),
            label: Text(
              _isScanning
                  ? 'Scanning…'
                  : 'Scan ${_selected.length} image${_selected.length != 1 ? 's' : ''}',
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 72,
            color: theme.colorScheme.primary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            'Select up to $_maxImages images\nor take a photo to scan.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsForm(ThemeData theme) {
    final locText = _position == null
        ? 'Location: Not available (scan will still work)'
        : 'Location: ${_position!.latitude.toStringAsFixed(5)}, ${_position!.longitude.toStringAsFixed(5)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(locText, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Transport Details (optional)'),
          children: [
            TextField(
              controller: _transportHoursCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Transport Duration (hours)',
                hintText: 'e.g. 2.5',
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cooling Used'),
              value: _transportCooling,
              onChanged: (v) => setState(() => _transportCooling = v),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(_transportType),
              initialValue: _transportType,
              items: const [
                'Motorcycle',
                'Tricycle',
                'Delivery Van',
                'Refrigerated Truck',
                'On Foot',
                'Other',
                'Unknown',
              ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() => _transportType = v ?? 'Unknown'),
              decoration: const InputDecoration(labelText: 'Transport Type'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _transportNotesCtrl,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
          ],
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Supplier (optional)'),
          children: [
            TextField(
              controller: _supplierNameCtrl,
              decoration: const InputDecoration(labelText: 'Supplier Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _supplierIdCtrl,
              decoration: const InputDecoration(labelText: 'Supplier ID / Stall No.'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImageGrid() {
    return GridView.builder(
      itemCount: _selected.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
      ),
      itemBuilder: (_, i) => Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(File(_selected[i].path), fit: BoxFit.cover),
          ),
          if (!_isScanning)
            Positioned(
              top: 2,
              right: 2,
              child: GestureDetector(
                onTap: () => _removeImage(i),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.close, size: 18, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
