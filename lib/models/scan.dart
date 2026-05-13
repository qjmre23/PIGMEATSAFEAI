import 'detection.dart';
import 'finding.dart';

class Scan {
  final int? id;
  final String originalImagePath;
  final String processedImagePath;
  final DateTime timestamp;
  final List<Detection> detections;
  final List<Finding> findings;
  final String? notes;

  // Legacy analysis fields from /analyze endpoint (kept for backward compatibility)
  final String? verdict;
  final String? analysisConfidence;
  final String? summaryVerdict;
  final String? recommendedAction;

  // PigmeatSafeAI extended fields (/predict)
  final double? lat;
  final double? lon;
  final double? tempCelsius;
  final double? humidityPercent;
  final String? weatherDescription;
  final String? climateRisk;
  final double? transportHours;
  final bool transportCooling;
  final String? transportType;
  final String? transportNotes;
  final String? transportRisk;
  final String? transportRiskNote;
  final String? supplierName;
  final String? supplierId;
  final String? supplierRisk;
  final double? shelfLifeHours;
  final String? shelfLifeLabel;
  final String? decision;
  final String? llmExplanation;

  const Scan({
    this.id,
    required this.originalImagePath,
    required this.processedImagePath,
    required this.timestamp,
    this.detections = const [],
    this.findings = const [],
    this.notes,
    this.verdict,
    this.analysisConfidence,
    this.summaryVerdict,
    this.recommendedAction,
    this.lat,
    this.lon,
    this.tempCelsius,
    this.humidityPercent,
    this.weatherDescription,
    this.climateRisk,
    this.transportHours,
    this.transportCooling = false,
    this.transportType,
    this.transportNotes,
    this.transportRisk,
    this.transportRiskNote,
    this.supplierName,
    this.supplierId,
    this.supplierRisk,
    this.shelfLifeHours,
    this.shelfLifeLabel,
    this.decision,
    this.llmExplanation,
  });

  Scan copyWith({
    int? id,
    String? originalImagePath,
    String? processedImagePath,
    DateTime? timestamp,
    List<Detection>? detections,
    List<Finding>? findings,
    String? notes,
    String? verdict,
    String? analysisConfidence,
    String? summaryVerdict,
    String? recommendedAction,
    double? lat,
    double? lon,
    double? tempCelsius,
    double? humidityPercent,
    String? weatherDescription,
    String? climateRisk,
    double? transportHours,
    bool? transportCooling,
    String? transportType,
    String? transportNotes,
    String? transportRisk,
    String? transportRiskNote,
    String? supplierName,
    String? supplierId,
    String? supplierRisk,
    double? shelfLifeHours,
    String? shelfLifeLabel,
    String? decision,
    String? llmExplanation,
  }) =>
      Scan(
        id: id ?? this.id,
        originalImagePath: originalImagePath ?? this.originalImagePath,
        processedImagePath: processedImagePath ?? this.processedImagePath,
        timestamp: timestamp ?? this.timestamp,
        detections: detections ?? this.detections,
        findings: findings ?? this.findings,
        notes: notes ?? this.notes,
        verdict: verdict ?? this.verdict,
        analysisConfidence: analysisConfidence ?? this.analysisConfidence,
        summaryVerdict: summaryVerdict ?? this.summaryVerdict,
        recommendedAction: recommendedAction ?? this.recommendedAction,
        lat: lat ?? this.lat,
        lon: lon ?? this.lon,
        tempCelsius: tempCelsius ?? this.tempCelsius,
        humidityPercent: humidityPercent ?? this.humidityPercent,
        weatherDescription: weatherDescription ?? this.weatherDescription,
        climateRisk: climateRisk ?? this.climateRisk,
        transportHours: transportHours ?? this.transportHours,
        transportCooling: transportCooling ?? this.transportCooling,
        transportType: transportType ?? this.transportType,
        transportNotes: transportNotes ?? this.transportNotes,
        transportRisk: transportRisk ?? this.transportRisk,
        transportRiskNote: transportRiskNote ?? this.transportRiskNote,
        supplierName: supplierName ?? this.supplierName,
        supplierId: supplierId ?? this.supplierId,
        supplierRisk: supplierRisk ?? this.supplierRisk,
        shelfLifeHours: shelfLifeHours ?? this.shelfLifeHours,
        shelfLifeLabel: shelfLifeLabel ?? this.shelfLifeLabel,
        decision: decision ?? this.decision,
        llmExplanation: llmExplanation ?? this.llmExplanation,
      );

  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'original_image_path': originalImagePath,
        'processed_image_path': processedImagePath,
        'timestamp': timestamp.toIso8601String(),
        if (notes != null) 'notes': notes,
        if (verdict != null) 'verdict': verdict,
        if (analysisConfidence != null) 'analysis_confidence': analysisConfidence,
        if (summaryVerdict != null) 'summary_verdict': summaryVerdict,
        if (recommendedAction != null) 'recommended_action': recommendedAction,
        'lat': lat,
        'lon': lon,
        'temp_celsius': tempCelsius,
        'humidity_percent': humidityPercent,
        'weather_description': weatherDescription,
        'climate_risk': climateRisk,
        'transport_hours': transportHours,
        'transport_cooling': transportCooling ? 1 : 0,
        'transport_type': transportType,
        'transport_notes': transportNotes,
        'transport_risk': transportRisk,
        'transport_risk_note': transportRiskNote,
        'supplier_name': supplierName,
        'supplier_id': supplierId,
        'supplier_risk': supplierRisk,
        'shelf_life_hours': shelfLifeHours,
        'shelf_life_label': shelfLifeLabel,
        'decision': decision,
        'llm_explanation': llmExplanation,
      };

  factory Scan.fromDbMap(Map<String, dynamic> map) => Scan(
        id: (map['id'] as num).toInt(),
        originalImagePath: map['original_image_path'] as String,
        processedImagePath: map['processed_image_path'] as String,
        timestamp: DateTime.parse(map['timestamp'] as String),
        notes: map['notes'] as String?,
        verdict: map['verdict'] as String?,
        analysisConfidence: map['analysis_confidence'] as String?,
        summaryVerdict: map['summary_verdict'] as String?,
        recommendedAction: map['recommended_action'] as String?,
        lat: (map['lat'] as num?)?.toDouble(),
        lon: (map['lon'] as num?)?.toDouble(),
        tempCelsius: (map['temp_celsius'] as num?)?.toDouble(),
        humidityPercent: (map['humidity_percent'] as num?)?.toDouble(),
        weatherDescription: map['weather_description'] as String?,
        climateRisk: map['climate_risk'] as String?,
        transportHours: (map['transport_hours'] as num?)?.toDouble(),
        transportCooling: ((map['transport_cooling'] as num?)?.toInt() ?? 0) == 1,
        transportType: map['transport_type'] as String?,
        transportNotes: map['transport_notes'] as String?,
        transportRisk: map['transport_risk'] as String?,
        transportRiskNote: map['transport_risk_note'] as String?,
        supplierName: map['supplier_name'] as String?,
        supplierId: map['supplier_id'] as String?,
        supplierRisk: map['supplier_risk'] as String?,
        shelfLifeHours: (map['shelf_life_hours'] as num?)?.toDouble(),
        shelfLifeLabel: map['shelf_life_label'] as String?,
        decision: map['decision'] as String?,
        llmExplanation: map['llm_explanation'] as String?,
      );
}
