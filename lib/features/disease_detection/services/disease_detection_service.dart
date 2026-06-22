import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/disease_detection_result.dart';

class DiseaseDetectionService {
  static const String _modelAssetPath =
      'assets/models/plant_model_float32.tflite';
  static const String _labelsAssetPath =
      'assets/data/plant_disease_labels.json';
  static const String _infoAssetPath = 'assets/data/plant_disease_info.json';

  Interpreter? _interpreter;
  bool _attemptedInit = false;
  List<String> _labels = const [];
  Map<String, _DiseaseInfo> _diseaseInfoByName = const {};

  Future<DiseaseDetectionResult> detectDisease(File imageFile) async {
    await _ensureModelLoaded();

    if (_interpreter != null && _labels.isNotEmpty) {
      try {
        return _detectWithModel(imageFile);
      } catch (_) {
        return _detectWithHeuristic(imageFile);
      }
    }

    return _detectWithHeuristic(imageFile);
  }

  Future<void> _ensureModelLoaded() async {
    if (_attemptedInit) {
      return;
    }
    _attemptedInit = true;

    try {
      final options = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset(
        _modelAssetPath,
        options: options,
      );
      _labels = await _loadLabels();
      _diseaseInfoByName = await _loadDiseaseInfo();
    } catch (_) {
      _interpreter = null;
      _labels = const [];
      _diseaseInfoByName = const {};
    }
  }

  Future<DiseaseDetectionResult> _detectWithModel(File imageFile) async {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw Exception('Model is not initialized');
    }

    final bytes = await imageFile.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) {
      throw Exception('Unable to process image. Please choose another photo.');
    }

    final inputShape = interpreter.getInputTensor(0).shape;
    if (inputShape.length < 4) {
      throw Exception('Unexpected model input shape.');
    }

    final inputHeight = inputShape[1];
    final inputWidth = inputShape[2];
    final inputChannels = inputShape[3];

    final input = _buildInputTensor(
      image,
      width: inputWidth,
      height: inputHeight,
      channels: inputChannels,
    );

    final outputShape = interpreter.getOutputTensor(0).shape;
    final batchSize = outputShape.isEmpty ? 1 : outputShape[0];
    final classesCount = outputShape.isEmpty
        ? _labels.length
        : outputShape.last;
    final output = List.generate(
      batchSize,
      (_) => List<double>.filled(classesCount, 0),
    );

    interpreter.run(input, output);

    final rawScores = output.first;
    final scores = _normalizedScores(rawScores);
    if (scores.isEmpty) {
      return _detectWithHeuristic(imageFile);
    }
    final topIndex = _argmax(scores);
    final confidence = scores[topIndex].clamp(0.0, 1.0);

    final rawLabel = topIndex < _labels.length
        ? _labels[topIndex]
        : 'Unknown_condition';

    final details = _diseaseInfoByName[rawLabel];
    final isHealthy = rawLabel.toLowerCase().contains('healthy');
    final conditionName = _humanizeLabel(rawLabel);

    return DiseaseDetectionResult(
      diseaseName: conditionName,
      confidence: confidence,
      description:
          details?.cause ??
          'Model matched this image to the selected disease class.',
      treatment:
          details?.cure ??
          'Follow local agronomy guidance for targeted treatment.',
      preventionTips: _buildPreventionTips(rawLabel, isHealthy),
      isHealthy: isHealthy,
    );
  }

  Future<List<String>> _loadLabels() async {
    final raw = await rootBundle.loadString(_labelsAssetPath);
    final decoded = jsonDecode(raw);

    if (decoded is! Map<String, dynamic>) {
      return const [];
    }

    final sortedKeys = decoded.keys.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    return sortedKeys.map((key) => decoded[key].toString()).toList();
  }

  Future<Map<String, _DiseaseInfo>> _loadDiseaseInfo() async {
    final raw = await rootBundle.loadString(_infoAssetPath);
    final decoded = jsonDecode(raw);

    if (decoded is! List) {
      return const {};
    }

    final map = <String, _DiseaseInfo>{};
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) {
        continue;
      }

      final name = entry['name']?.toString();
      if (name == null || name.isEmpty) {
        continue;
      }

      map[name] = _DiseaseInfo(
        cause: entry['cause']?.toString() ?? 'Unknown cause.',
        cure: entry['cure']?.toString() ?? 'No cure guidance available.',
      );
    }
    return map;
  }

  List<List<List<List<double>>>> _buildInputTensor(
    img.Image image, {
    required int width,
    required int height,
    required int channels,
  }) {
    final resized = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );

    final tensor = List.generate(
      1,
      (_) => List.generate(
        height,
        (_) => List.generate(width, (_) => List<double>.filled(channels, 0)),
      ),
    );

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = resized.getPixel(x, y);
        final red = pixel.r / 255.0;
        final green = pixel.g / 255.0;
        final blue = pixel.b / 255.0;

        if (channels == 1) {
          tensor[0][y][x][0] = (red + green + blue) / 3;
          continue;
        }

        tensor[0][y][x][0] = red;
        if (channels > 1) {
          tensor[0][y][x][1] = green;
        }
        if (channels > 2) {
          tensor[0][y][x][2] = blue;
        }
        if (channels > 3) {
          tensor[0][y][x][3] = 1.0;
        }
      }
    }

    return tensor;
  }

  List<double> _normalizedScores(List<double> scores) {
    if (scores.isEmpty) {
      return const [];
    }

    final minValue = scores.reduce((a, b) => a < b ? a : b);
    final maxValue = scores.reduce((a, b) => a > b ? a : b);
    final sum = scores.fold<double>(0, (prev, e) => prev + e);

    final alreadyProbabilities =
        minValue >= 0 && maxValue <= 1.0 && sum > 0.8 && sum < 1.2;

    if (alreadyProbabilities) {
      return scores;
    }

    final exps = scores.map((value) => _safeExp(value)).toList();
    final expSum = exps.fold<double>(0, (prev, e) => prev + e);
    if (expSum == 0) {
      return List<double>.filled(scores.length, 1 / scores.length);
    }

    return exps.map((value) => value / expSum).toList();
  }

  double _safeExp(double value) {
    final clipped = value.clamp(-20.0, 20.0);
    return math.exp(clipped);
  }

  int _argmax(List<double> values) {
    if (values.isEmpty) {
      return 0;
    }

    int bestIndex = 0;
    double bestValue = values[0];
    for (int index = 1; index < values.length; index++) {
      if (values[index] > bestValue) {
        bestValue = values[index];
        bestIndex = index;
      }
    }
    return bestIndex;
  }

  String _humanizeLabel(String rawLabel) {
    if (rawLabel == 'Background_without_leaves') {
      return 'No Leaf Detected';
    }

    final parts = rawLabel.split('___');
    if (parts.length == 2) {
      final crop = _cleanToken(parts[0]);
      final condition = _cleanToken(parts[1]);
      return '$crop - $condition';
    }

    return _cleanToken(rawLabel);
  }

  String _cleanToken(String text) {
    return text.replaceAll('_', ' ').replaceAll(',', '').trim();
  }

  String _buildPreventionTips(String rawLabel, bool isHealthy) {
    if (rawLabel == 'Background_without_leaves') {
      return 'Capture a clear close-up of one leaf against a simple background.';
    }

    if (isHealthy) {
      return 'Keep regular scouting, irrigation balance, and field hygiene to maintain plant health.';
    }

    final lower = rawLabel.toLowerCase();
    if (lower.contains('virus')) {
      return 'Control vector insects, sanitize tools, and remove infected plants early.';
    }
    if (lower.contains('bacterial')) {
      return 'Avoid overhead irrigation, sanitize equipment, and rotate crops.';
    }

    return 'Improve airflow, avoid prolonged leaf wetness, and follow crop rotation practices.';
  }

  Future<DiseaseDetectionResult> _detectWithHeuristic(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) {
      throw Exception('Unable to process image. Please choose another photo.');
    }

    final stats = _analyzePixels(image);
    return _classify(stats);
  }

  _LeafStats _analyzePixels(img.Image image) {
    int sampled = 0;
    int green = 0;
    int yellow = 0;
    int brown = 0;
    int dark = 0;
    int white = 0;

    final xStep = (image.width / 120).ceil().clamp(1, image.width);
    final yStep = (image.height / 120).ceil().clamp(1, image.height);

    for (int y = 0; y < image.height; y += yStep) {
      for (int x = 0; x < image.width; x += xStep) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r / 255.0;
        final g = pixel.g / 255.0;
        final b = pixel.b / 255.0;

        final hsv = _rgbToHsv(r, g, b);
        final hue = hsv.h;
        final saturation = hsv.s;
        final value = hsv.v;

        sampled++;

        if (hue >= 70 && hue <= 170 && saturation > 0.2 && value > 0.15) {
          green++;
        }
        if (hue >= 35 && hue <= 70 && saturation > 0.2 && value > 0.2) {
          yellow++;
        }
        if (hue >= 10 && hue <= 35 && saturation > 0.25 && value < 0.75) {
          brown++;
        }
        if (value < 0.22) {
          dark++;
        }
        if (saturation < 0.12 && value > 0.75) {
          white++;
        }
      }
    }

    final total = sampled == 0 ? 1 : sampled;
    return _LeafStats(
      greenRatio: green / total,
      yellowRatio: yellow / total,
      brownRatio: brown / total,
      darkRatio: dark / total,
      whiteRatio: white / total,
    );
  }

  DiseaseDetectionResult _classify(_LeafStats stats) {
    if (stats.greenRatio < 0.18) {
      return DiseaseDetectionResult(
        diseaseName: 'Low Leaf Visibility',
        confidence: 0.58,
        description:
            'The image does not clearly show a green crop leaf. Detection quality is limited.',
        treatment:
            'Retake a close-up photo of a single affected leaf in good light.',
        preventionTips:
            'Avoid blurry shots and keep the leaf centered in the frame.',
        isHealthy: false,
      );
    }

    if (stats.darkRatio > 0.28 && stats.brownRatio > 0.12) {
      final confidence = _scaledConfidence(
        (stats.darkRatio + stats.brownRatio) / 2,
        0.2,
        0.5,
      );
      return DiseaseDetectionResult(
        diseaseName: 'Late Blight (Likely)',
        confidence: confidence,
        description:
            'Dark and necrotic patch patterns suggest a blight-like infection on the leaf.',
        treatment:
            'Remove heavily infected leaves and apply a recommended fungicide.',
        preventionTips:
            'Improve air circulation and avoid watering late in the day.',
        isHealthy: false,
      );
    }

    if (stats.yellowRatio > 0.24 && stats.brownRatio > 0.08) {
      final confidence = _scaledConfidence(
        (stats.yellowRatio + stats.brownRatio) / 2,
        0.16,
        0.4,
      );
      return DiseaseDetectionResult(
        diseaseName: 'Early Blight (Likely)',
        confidence: confidence,
        description:
            'Yellowing with brown lesion regions indicates an early blight-like pattern.',
        treatment:
            'Prune infected foliage and apply preventive fungicide as directed.',
        preventionTips:
            'Rotate crops and keep leaves dry to reduce fungal spread.',
        isHealthy: false,
      );
    }

    if (stats.whiteRatio > 0.2 && stats.greenRatio < 0.45) {
      final confidence = _scaledConfidence(stats.whiteRatio, 0.15, 0.4);
      return DiseaseDetectionResult(
        diseaseName: 'Powdery Mildew (Likely)',
        confidence: confidence,
        description:
            'Whitish, low-saturation surface coverage suggests mildew-like residue.',
        treatment:
            'Use sulfur or potassium bicarbonate sprays according to guidelines.',
        preventionTips:
            'Reduce humidity and ensure spacing between plants for airflow.',
        isHealthy: false,
      );
    }

    if (stats.yellowRatio > 0.3 && stats.darkRatio < 0.1) {
      final confidence = _scaledConfidence(stats.yellowRatio, 0.25, 0.5);
      return DiseaseDetectionResult(
        diseaseName: 'Nutrient Deficiency (Possible)',
        confidence: confidence,
        description:
            'General yellowing with limited lesions may indicate chlorosis or nutrient stress.',
        treatment:
            'Check soil nutrients and apply balanced fertilizer based on soil test.',
        preventionTips:
            'Monitor pH and maintain consistent irrigation and nutrient supply.',
        isHealthy: false,
      );
    }

    return DiseaseDetectionResult(
      diseaseName: 'Healthy Leaf',
      confidence: _scaledConfidence(stats.greenRatio, 0.35, 0.8),
      description:
          'Leaf color distribution looks healthy with no dominant disease pattern.',
      treatment: 'No treatment needed. Continue routine monitoring.',
      preventionTips:
          'Maintain good irrigation, hygiene, and periodic crop inspection.',
      isHealthy: true,
    );
  }

  double _scaledConfidence(double value, double min, double max) {
    final normalized = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return 0.55 + (normalized * 0.43);
  }

  _HsvColor _rgbToHsv(double r, double g, double b) {
    final maxChannel = [r, g, b].reduce((a, bVal) => a > bVal ? a : bVal);
    final minChannel = [r, g, b].reduce((a, bVal) => a < bVal ? a : bVal);
    final delta = maxChannel - minChannel;

    double hue = 0;
    if (delta != 0) {
      if (maxChannel == r) {
        hue = 60 * (((g - b) / delta) % 6);
      } else if (maxChannel == g) {
        hue = 60 * (((b - r) / delta) + 2);
      } else {
        hue = 60 * (((r - g) / delta) + 4);
      }
    }

    if (hue < 0) {
      hue += 360;
    }

    final saturation = maxChannel == 0 ? 0.0 : delta / maxChannel;
    final value = maxChannel;

    return _HsvColor(h: hue, s: saturation, v: value);
  }
}

class _LeafStats {
  final double greenRatio;
  final double yellowRatio;
  final double brownRatio;
  final double darkRatio;
  final double whiteRatio;

  const _LeafStats({
    required this.greenRatio,
    required this.yellowRatio,
    required this.brownRatio,
    required this.darkRatio,
    required this.whiteRatio,
  });
}

class _HsvColor {
  final double h;
  final double s;
  final double v;

  const _HsvColor({required this.h, required this.s, required this.v});
}

class _DiseaseInfo {
  final String cause;
  final String cure;

  const _DiseaseInfo({required this.cause, required this.cure});
}
