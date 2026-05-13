import 'package:flutter/material.dart';

import '../models/supplier.dart';
import '../services/supplier_service.dart';
import '../widgets/supplier_card.dart';
import 'supplier_detail_screen.dart';

class SupplierListScreen extends StatefulWidget {
  const SupplierListScreen({super.key});

  @override
  State<SupplierListScreen> createState() => _SupplierListScreenState();
}

class _SupplierListScreenState extends State<SupplierListScreen> {
  final _svc = SupplierService();
  bool _loading = true;
  String? _error;
  List<Supplier> _suppliers = const [];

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
      final items = await _svc.fetchSuppliers();
      if (!mounted) return;
      setState(() => _suppliers = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Supplier Profiles')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(children: const [SizedBox(height: 240), Center(child: CircularProgressIndicator())])
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Text('Failed to load suppliers.\n\n$_error'),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : _suppliers.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 240),
                          Center(child: Text('No supplier profiles yet.')),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _suppliers.length,
                        itemBuilder: (_, i) {
                          final s = _suppliers[i];
                          return SupplierCard(
                            supplier: s,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SupplierDetailScreen(supplier: s),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}

