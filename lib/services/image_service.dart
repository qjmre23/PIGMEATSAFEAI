import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/detection.dart';

class ImageService {
  static final ImageService _instance = ImageService._internal();
  factory ImageService() => _instance;
  ImageService._internal();

  /// Copies the original image to app-internal storage. Returns the new path.
  Future<String> copyToAppStorage(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final origDir = Directory(p.join(docsDir.path, 'originals'));
    if (!await origDir.exists()) await origDir.create(recursive: true);
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final filename = 'orig_${DateTime.now().millisecondsSinceEpoch}$ext';
    final destPath = p.join(origDir.path, filename);
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  /// Loads an image, draws bounding boxes for [detections], and returns JPEG bytes.
  Future<Uint8List> drawDetections(
    String imagePath,
    List<Detection> detections,
  ) async {
    final bytes = await File(imagePath).readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) throw Exception('Failed to decode: $imagePath');

    final boxColors = [
      img.ColorRgb8(220, 50, 50),
      img.ColorRgb8(50, 130, 220),
      img.ColorRgb8(50, 200, 50),
      img.ColorRgb8(220, 180, 30),
      img.ColorRgb8(180, 50, 220),
      img.ColorRgb8(30, 200, 200),
      img.ColorRgb8(220, 100, 30),
      img.ColorRgb8(30, 220, 140),
    ];

    final w = image.width;
    final h = image.height;
    for (int i = 0; i < detections.length; i++) {
      final det = detections[i];
      final color = boxColors[det.classIndex % boxColors.length];
      final x1 = (det.x * w).round().clamp(0, w - 1);
      final y1 = (det.y * h).round().clamp(0, h - 1);
      final x2 = ((det.x + det.width) * w).round().clamp(1, w);
      final y2 = ((det.y + det.height) * h).round().clamp(1, h);
      img.drawRect(image, x1: x1, y1: y1, x2: x2, y2: y2, color: color, thickness: 3);
    }

    return Uint8List.fromList(img.encodeJpg(image, quality: 88));
  }
}
