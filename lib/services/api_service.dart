import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants.dart';
import '../models/scan_result.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  Future<ScanResult> submitScan({
    required String imagePath,
    double? lat,
    double? lon,
    double? transportHours,
    required bool transportCooling,
    required String transportType,
    required String transportNotes,
    String? supplierName,
    String? supplierId,
  }) async {
    final uri = Uri.parse('$kBackendUrl/predict');
    final request = http.MultipartRequest('POST', uri);

    request.files.add(await http.MultipartFile.fromPath('image', imagePath));

    void addField(String key, String? value) {
      if (value == null) return;
      request.fields[key] = value;
    }

    if (lat != null) addField('lat', lat.toString());
    if (lon != null) addField('lon', lon.toString());
    if (transportHours != null) addField('transport_hours', transportHours.toString());
    addField('transport_cooling', transportCooling ? 'true' : 'false');
    addField('transport_type', transportType);
    addField('transport_notes', transportNotes);
    if (supplierName != null && supplierName.trim().isNotEmpty) {
      addField('supplier_name', supplierName.trim());
    }
    if (supplierId != null && supplierId.trim().isNotEmpty) {
      addField('supplier_id', supplierId.trim());
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200) {
      throw Exception('Backend returned ${response.statusCode}: ${response.body}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ScanResult.fromJson(body);
  }

  Uri _supplierUri(String path) => Uri.parse('$kBackendUrl$path');

  Future<List<Map<String, dynamic>>> fetchSuppliersRaw() async {
    final r = await http.get(_supplierUri('/suppliers'));
    if (r.statusCode != 200) {
      throw Exception('Supplier API ${r.statusCode}: ${r.body}');
    }
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    final arr = (body['suppliers'] as List<dynamic>? ?? []);
    return arr.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> fetchSupplierScansRaw(String supplierName) async {
    final encoded = Uri.encodeComponent(supplierName);
    final r = await http.get(_supplierUri('/suppliers/$encoded/scans'));
    if (r.statusCode != 200) {
      throw Exception('Supplier scans API ${r.statusCode}: ${r.body}');
    }
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    final arr = (body['scans'] as List<dynamic>? ?? []);
    return arr.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}

