/// Legacy service kept for compatibility with older builds.
///
/// PigmeatSafeAI uses `ApiService` + `/predict` instead.
class DetectionApiService {
  static const double metricPrecision = 0.90762;
  static const double metricRecall = 0.92082;
  static const double metricMaP50 = 0.91848;
  static const double metricIoU = 0.93811;
}
