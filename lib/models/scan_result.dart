import 'finding.dart';
import 'weather_data.dart';

class ScanResult {
  final String label; // fresh_meat | adulterated
  final double confidence; // 0..1
  final List<double>? bbox; // [x1,y1,x2,y2]
  final List<Finding> findings;
  final WeatherData? weather;
  final String climateRisk; // LOW/MODERATE/HIGH/UNKNOWN
  final String transportRisk; // LOW/MODERATE/HIGH/UNKNOWN
  final String transportRiskNote;
  final String supplierRisk; // LOW/MODERATE/HIGH/UNKNOWN
  final double shelfLifeHours;
  final String shelfLifeLabel;
  final String decision; // SELL/HOLD/REJECT
  final String? llmExplanation;

  const ScanResult({
    required this.label,
    required this.confidence,
    required this.bbox,
    required this.findings,
    required this.weather,
    required this.climateRisk,
    required this.transportRisk,
    required this.transportRiskNote,
    required this.supplierRisk,
    required this.shelfLifeHours,
    required this.shelfLifeLabel,
    required this.decision,
    required this.llmExplanation,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
        label: json['label'] as String,
        confidence: (json['confidence'] as num).toDouble(),
        bbox: (json['bbox'] as List<dynamic>?)
            ?.map((e) => (e as num).toDouble())
            .toList(),
        findings: ((json['findings'] as List<dynamic>?) ?? [])
            .map((e) => Finding.fromPredictJson(e as Map<String, dynamic>))
            .toList(),
        weather: json['weather'] == null
            ? null
            : WeatherData.fromJson(json['weather'] as Map<String, dynamic>),
        climateRisk: json['climate_risk'] as String? ?? 'UNKNOWN',
        transportRisk: json['transport_risk'] as String? ?? 'UNKNOWN',
        transportRiskNote: json['transport_risk_note'] as String? ?? '',
        supplierRisk: json['supplier_risk'] as String? ?? 'UNKNOWN',
        shelfLifeHours: (json['shelf_life_hours'] as num?)?.toDouble() ?? 0.0,
        shelfLifeLabel: json['shelf_life_label'] as String? ?? '',
        decision: json['decision'] as String? ?? 'HOLD',
        llmExplanation: json['llm_explanation'] as String?,
      );
}

