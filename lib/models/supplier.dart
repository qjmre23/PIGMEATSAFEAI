class Supplier {
  final String supplierName;
  final String? supplierId;
  final int totalScans;
  final int freshCount;
  final int adulteratedCount;
  final String riskLevel; // LOW / MODERATE / HIGH / UNKNOWN
  final DateTime? lastScanDate;

  const Supplier({
    required this.supplierName,
    this.supplierId,
    required this.totalScans,
    required this.freshCount,
    required this.adulteratedCount,
    required this.riskLevel,
    this.lastScanDate,
  });

  double get adulteratedPercent =>
      totalScans <= 0 ? 0.0 : (adulteratedCount / totalScans) * 100.0;

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        supplierName: (json['supplier_name'] as String?) ?? '',
        supplierId: json['supplier_id'] as String?,
        totalScans: (json['total_scans'] as num?)?.toInt() ?? 0,
        freshCount: (json['fresh_count'] as num?)?.toInt() ?? 0,
        adulteratedCount: (json['adulterated_count'] as num?)?.toInt() ?? 0,
        riskLevel: (json['risk_level'] as String?) ?? 'UNKNOWN',
        lastScanDate: json['last_scan_date'] != null
            ? DateTime.tryParse(json['last_scan_date'] as String)
            : null,
      );
}

