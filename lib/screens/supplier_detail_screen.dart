import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/supplier.dart';
import '../services/supplier_service.dart';

class SupplierDetailScreen extends StatefulWidget {
  final Supplier supplier;

  const SupplierDetailScreen({super.key, required this.supplier});

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  final _svc = SupplierService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _scans = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _svc.fetchSupplierScans(widget.supplier.supplierName);
      if (!mounted) return;
      setState(() => _scans = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _decisionColor(String d) => switch (d.toUpperCase()) {
        'SELL' => Colors.green,
        'REJECT' => Colors.red,
        _ => Colors.orange,
      };

  @override
  Widget build(BuildContext context) {
    final s = widget.supplier;
    return Scaffold(
      appBar: AppBar(title: Text(s.supplierName)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(children: const [SizedBox(height: 240), Center(child: CircularProgressIndicator())])
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Text('Failed to load scans.\n\n$_error'),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total Scans: ${s.totalScans}'),
                              Text('Fresh: ${s.freshCount}'),
                              Text('Adulterated: ${s.adulteratedCount}'),
                              Text('Risk Level: ${s.riskLevel}'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Past Scans',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      if (_scans.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Center(child: Text('No scans yet.')),
                        )
                      else
                        ..._scans.map((scan) {
                          final dt = scan['scan_date'] != null
                              ? DateTime.tryParse(scan['scan_date'] as String)
                              : null;
                          final dateStr = dt == null
                              ? '—'
                              : DateFormat('MMM d, yyyy  hh:mm a').format(dt.toLocal());
                          final label = (scan['label'] as String?) ?? '—';
                          final conf = (scan['confidence'] as num?)?.toDouble();
                          final decision = (scan['decision'] as String?) ?? 'HOLD';
                          final shelf = (scan['shelf_life_hours'] as num?)?.toDouble();

                          return Card(
                            child: ListTile(
                              title: Text('$label  ·  ${conf == null ? '—' : (conf * 100).toStringAsFixed(1)}%'),
                              subtitle: Text('$dateStr\nShelf life (hrs): ${shelf?.toStringAsFixed(1) ?? '—'}'),
                              isThreeLine: true,
                              trailing: Chip(
                                label: Text(
                                  decision.toUpperCase(),
                                  style: TextStyle(
                                    color: _decisionColor(decision),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                backgroundColor:
                                    _decisionColor(decision).withValues(alpha: 0.1),
                                side: BorderSide(
                                  color: _decisionColor(decision).withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
      ),
    );
  }
}

