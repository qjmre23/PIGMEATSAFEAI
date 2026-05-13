import '../models/supplier.dart';

import 'api_service.dart';

class SupplierService {
  final _api = ApiService();

  Future<List<Supplier>> fetchSuppliers() async {
    final raw = await _api.fetchSuppliersRaw();
    return raw.map(Supplier.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> fetchSupplierScans(String supplierName) async {
    return _api.fetchSupplierScansRaw(supplierName);
  }
}

