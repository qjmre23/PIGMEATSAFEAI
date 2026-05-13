import 'package:flutter/material.dart';

import '../models/detection.dart';

/// Draws bounding boxes and confidence labels over a 640×640 canvas.
///
/// Wrap inside a [FittedBox] → [SizedBox(640, 640)] → [Stack] to get
/// pixel-perfect scaling at any display size.
class DetectionOverlayPainter extends CustomPainter {
  final List<Detection> detections;

  static const List<Color> palette = [
    Color(0xFFE53935), // red
    Color(0xFF1E88E5), // blue
    Color(0xFF43A047), // green
    Color(0xFFFB8C00), // orange
    Color(0xFF8E24AA), // purple
    Color(0xFF00ACC1), // cyan
    Color(0xFFD81B60), // pink
    Color(0xFF00897B), // teal
    Color(0xFFFFB300), // amber
    Color(0xFF6D4C41), // brown
  ];

  const DetectionOverlayPainter({required this.detections});

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < detections.length; i++) {
      final det = detections[i];
      final color = palette[det.classIndex % palette.length];

      final rect = Rect.fromLTWH(
        det.x * size.width,
        det.y * size.height,
        det.width * size.width,
        det.height * size.height,
      );

      // Box stroke
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      // Label text
      final label =
          '${det.className}  ${(det.confidence * 100).toStringAsFixed(0)}%';
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);

      final labelH = textPainter.height + 4;
      final labelW = textPainter.width + 8;
      final labelTop = (rect.top - labelH).clamp(0.0, size.height - labelH);

      canvas.drawRect(
        Rect.fromLTWH(rect.left, labelTop, labelW, labelH),
        Paint()..color = color,
      );
      textPainter.paint(canvas, Offset(rect.left + 4, labelTop + 2));
    }
  }

  @override
  bool shouldRepaint(DetectionOverlayPainter old) =>
      old.detections != detections;
}
