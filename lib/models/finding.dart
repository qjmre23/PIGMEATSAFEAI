class Finding {
  final String observation;
  final String implication;
  final String classificationLabel;
  final String severity; // "critical" | "moderate" | "positive"

  const Finding({
    required this.observation,
    required this.implication,
    required this.classificationLabel,
    required this.severity,
  });

  Map<String, dynamic> toDbMap(int scanId) => {
        'scan_id': scanId,
        'observation': observation,
        'implication': implication,
        'classification_label': classificationLabel,
        'severity': severity,
      };

  factory Finding.fromDbMap(Map<String, dynamic> map) => Finding(
        observation: map['observation'] as String,
        implication: map['implication'] as String,
        classificationLabel: map['classification_label'] as String,
        severity: map['severity'] as String,
      );

  /// Parser for the new /predict response schema.
  /// Schema: { rule, severity: INFO|WARNING|CRITICAL, implication }
  factory Finding.fromPredictJson(Map<String, dynamic> json) {
    final sev = (json['severity'] as String?) ?? 'INFO';
    return Finding(
      observation: (json['rule'] as String?) ?? '',
      implication: (json['implication'] as String?) ?? '',
      classificationLabel: (json['rule'] as String?) ?? 'Finding',
      severity: sev.toLowerCase(), // keep existing UI mapping
    );
  }
}
