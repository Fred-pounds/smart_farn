class DiseaseDetectionResult {
  final String diseaseName;
  final double confidence;
  final String description;
  final String treatment;
  final String preventionTips;
  final bool isHealthy;

  const DiseaseDetectionResult({
    required this.diseaseName,
    required this.confidence,
    required this.description,
    required this.treatment,
    required this.preventionTips,
    required this.isHealthy,
  });

  String get confidencePercent => '${(confidence * 100).toStringAsFixed(1)}%';
}
