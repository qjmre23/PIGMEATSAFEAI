import 'package:flutter/material.dart';

class BBoxPainter extends CustomPainter {
  final List<double>? bbox; // x1,y1,x2,y2 in 640x640 pixel space
  final String label;
  final double confidence;

  const BBoxPainter({
    required this.bbox,
    required this.label,
    required this.confidence,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bbox == null || bbox!.length != 4) return;

    final color = label == 'fresh_meat' ? Colors.green : Colors.red;

    // Backend bbox is in pixel coordinates; existing UI uses 640×640.
    // Scale to current canvas.
    final sx = size.width / 640.0;
    final sy = size.height / 640.0;

    final x1 = bbox![0] * sx;
    final y1 = bbox![1] * sy;
    final x2 = bbox![2] * sx;
    final y2 = bbox![3] * sy;

    final rect = Rect.fromLTRB(x1, y1, x2, y2);

    canvas.drawRect(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final tagText =
        '${label.toUpperCase()} ${(confidence * 100).toStringAsFixed(1)}%';
    final tp = TextPainter(
      text: TextSpan(
        text: tagText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);

    final pad = 6.0;
    final tagRect = Rect.fromLTWH(
      rect.left,
      (rect.top - (tp.height + pad)).clamp(0, size.height - (tp.height + pad)),
      tp.width + pad * 2,
      tp.height + pad,
    );
    canvas.drawRect(tagRect, Paint()..color = color);
    tp.paint(canvas, Offset(tagRect.left + pad, tagRect.top + (pad / 2)));
  }

  @override
  bool shouldRepaint(covariant BBoxPainter oldDelegate) =>
      oldDelegate.bbox != bbox ||
      oldDelegate.label != label ||
      oldDelegate.confidence != confidence;
}

