class Detection {
  final int classIndex;
  final String className;
  final double confidence;

  /// Normalized [0, 1] top-left corner and dimensions in 640×640 image space.
  final double x;
  final double y;
  final double width;
  final double height;

  const Detection({
    required this.classIndex,
    required this.className,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  /// Pixel coordinates in 640×640 image space.
  double get pixelX => x * 640;
  double get pixelY => y * 640;
  double get pixelWidth => width * 640;
  double get pixelHeight => height * 640;

  Map<String, dynamic> toDbMap(int scanId) => {
        'scan_id': scanId,
        'class_index': classIndex,
        'class_name': className,
        'confidence': confidence,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };

  factory Detection.fromDbMap(Map<String, dynamic> map) => Detection(
        classIndex: (map['class_index'] as num).toInt(),
        className: map['class_name'] as String,
        confidence: (map['confidence'] as num).toDouble(),
        x: (map['x'] as num).toDouble(),
        y: (map['y'] as num).toDouble(),
        width: (map['width'] as num).toDouble(),
        height: (map['height'] as num).toDouble(),
      );

  @override
  String toString() =>
      'Detection($className, conf=${confidence.toStringAsFixed(2)}, '
      'x=$x, y=$y, w=$width, h=$height)';
}
