import 'package:flutter/foundation.dart';

import '../models/scan.dart';
import '../services/database_service.dart';

class ScanProvider extends ChangeNotifier {
  final _db = DatabaseService();

  List<Scan> _scans = [];
  bool _isLoading = false;
  String? _error;

  List<Scan> get scans => List.unmodifiable(_scans);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _scans = await _db.getAllScans();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Persists [scan] to the database and inserts it at the top of the list.
  /// Returns the saved [Scan] with its database ID.
  Future<Scan> addScan(Scan scan) async {
    final id = await _db.insertScan(scan);
    final saved = scan.copyWith(id: id);
    _scans.insert(0, saved);
    notifyListeners();
    return saved;
  }

  Future<void> deleteScan(int id) async {
    await _db.deleteScan(id);
    _scans.removeWhere((s) => s.id == id);
    notifyListeners();
  }
}
