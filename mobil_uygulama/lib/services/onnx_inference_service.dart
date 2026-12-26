import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

/// Tek bir sınıfın harf ve olasılık bilgisini temsil eder.
class LabelScore {
  final String letter;
  final double confidence;

  const LabelScore({
    required this.letter,
    required this.confidence,
  });

  int get confidencePercent => (confidence * 100).round().clamp(0, 100);
}

/// Tek bir model tahmin sonucunu temsil eder.
class PredictionResult {
  final String letter;
  final double confidence;
  final bool meetsThreshold;
  final List<LabelScore> topPredictions;

  const PredictionResult({
    required this.letter,
    required this.confidence,
    required this.meetsThreshold,
    this.topPredictions = const [],
  });

  int get confidencePercent => (confidence * 100).round().clamp(0, 100);
}

/// Cihaz içi (Mobil + Web) ONNX MobileNetV2 tahmin servisi.
///
/// `assets/models/tid_mobilenetv2.onnx` modelini ve `assets/models/labels.json`
/// sınıf haritasını yükler; ardışık karelerdeki titreşimi azaltmak için
/// kayan pencere (moving average) softmax yumuşatması uygular.
class OnnxInferenceService extends ChangeNotifier {
  static final OnnxInferenceService instance = OnnxInferenceService._internal();
  OnnxInferenceService._internal();

  static const String modelAssetPath = 'assets/models/tid_mobilenetv2.onnx';
  static const String labelsAssetPath = 'assets/models/labels.json';
  static const String inputName = 'input';
  static const String outputName = 'output';
  static const int inputSize = 224;
  static const int smoothingWindowSize = 5;

  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _session;
  List<String> _labels = const [];

  bool _isLoading = false;
  bool _isLoaded = false;
  String? _errorMessage;

  final List<List<double>> _probabilityHistory = [];
  Future<void>? _initFuture;

  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;
  int get classCount => _labels.length;
  List<String> get labels => List.unmodifiable(_labels);

  /// Modeli ve etiketleri bir kez yükler (tekrarlı çağrılarda mevcut oturumu korur).
  Future<bool> initialize() {
    if (_isLoaded && _session != null) return Future.value(true);
    _initFuture ??= _loadInternal();
    return _initFuture!.then((_) => _isLoaded);
  }

  Future<void> _loadInternal() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final labelsJson = await rootBundle.loadString(labelsAssetPath);
      final Map<String, dynamic> decoded =
          jsonDecode(labelsJson) as Map<String, dynamic>;

      final sortedKeys = decoded.keys.toList()
        ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
      _labels = [
        for (final key in sortedKeys) decoded[key].toString(),
      ];

      _session = await _ort.createSessionFromAsset(modelAssetPath);
      _isLoaded = true;
      _errorMessage = null;
    } catch (e) {
      _isLoaded = false;
      _session = null;
      _errorMessage = 'Model yüklenemedi: $e';
      _initFuture = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// `[1, 3, 224, 224]` NCHW Float32List tensörü üzerinde tahmin çalıştırır.
  Future<PredictionResult?> predict(
    Float32List inputTensorData, {
    double confidenceThreshold = 0.55,
    bool useSmoothing = true,
  }) async {
    return predictBest(
      [inputTensorData],
      confidenceThreshold: confidenceThreshold,
      useSmoothing: useSmoothing,
    );
  }

  /// Birden fazla aday tensör (ör. ön kamera aynalı + aynasız) üzerinde tahmin
  /// çalıştırır ve en yüksek olasılıklı (confidence) sonucu döndürür.
  Future<PredictionResult?> predictBest(
    List<Float32List> candidates, {
    double confidenceThreshold = 0.55,
    bool useSmoothing = false,
  }) async {
    if (candidates.isEmpty) return null;

    if (!_isLoaded || _session == null) {
      final ok = await initialize();
      if (!ok || _session == null) return null;
    }

    List<double>? bestProbabilities;
    double bestRawConfidence = -1.0;

    for (final candidate in candidates) {
      final probs = await _inferProbabilities(candidate);
      if (probs == null || probs.isEmpty) continue;

      double candidateMax = probs[0];
      for (int i = 1; i < probs.length; i++) {
        if (probs[i] > candidateMax) {
          candidateMax = probs[i];
        }
      }

      if (candidateMax > bestRawConfidence) {
        bestRawConfidence = candidateMax;
        bestProbabilities = probs;
      }
    }

    if (bestProbabilities == null) return null;

    final scores =
        useSmoothing ? _applySmoothing(bestProbabilities) : bestProbabilities;

    int bestIndex = 0;
    double bestScore = scores[0];
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > bestScore) {
        bestScore = scores[i];
        bestIndex = i;
      }
    }

    final topPredictions = buildTopPredictions(_labels, scores, topK: 3);

    return PredictionResult(
      letter: _labels[bestIndex],
      confidence: bestScore,
      meetsThreshold: bestScore >= confidenceThreshold,
      topPredictions: topPredictions,
    );
  }

  /// Olasılık vektöründen en yüksek [topK] sınıfı azalan sırada döndürür.
  static List<LabelScore> buildTopPredictions(
    List<String> labels,
    List<double> scores, {
    int topK = 3,
  }) {
    final count = math.min(labels.length, scores.length);
    if (count == 0 || topK <= 0) return const [];

    final indices = List<int>.generate(count, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));

    final limit = math.min(topK, count);
    return List<LabelScore>.unmodifiable([
      for (int i = 0; i < limit; i++)
        LabelScore(
          letter: labels[indices[i]],
          confidence: scores[indices[i]],
        ),
    ]);
  }

  Future<List<double>?> _inferProbabilities(Float32List inputTensorData) async {
    OrtValue? inputTensor;
    Map<String, OrtValue>? outputs;

    try {
      inputTensor = await OrtValue.fromList(
        inputTensorData,
        const [1, 3, inputSize, inputSize],
      );

      outputs = await _session!.run({inputName: inputTensor});
      final outputTensor = outputs[outputName] ?? outputs.values.first;
      final rawList = await outputTensor.asList();

      final logits = _flattenToDoubles(rawList);
      if (logits.isEmpty || logits.length != _labels.length) {
        return null;
      }

      return _softmax(logits);
    } catch (e) {
      debugPrint('ONNX tahmin hatası: $e');
      return null;
    } finally {
      await inputTensor?.dispose();
      if (outputs != null) {
        for (final tensor in outputs.values) {
          await tensor.dispose();
        }
      }
    }
  }

  /// Ardışık kare yumuşatma tamponunu sıfırlar.
  void resetSmoothing() {
    _probabilityHistory.clear();
  }

  List<double> _applySmoothing(List<double> current) {
    _probabilityHistory.add(current);
    if (_probabilityHistory.length > smoothingWindowSize) {
      _probabilityHistory.removeAt(0);
    }

    final int count = _probabilityHistory.length;
    final int classes = current.length;
    final averaged = List<double>.filled(classes, 0.0);

    for (final probs in _probabilityHistory) {
      for (int i = 0; i < classes; i++) {
        averaged[i] += probs[i];
      }
    }

    for (int i = 0; i < classes; i++) {
      averaged[i] /= count;
    }
    return averaged;
  }

  static List<double> _flattenToDoubles(List<dynamic> raw) {
    final result = <double>[];
    void walk(dynamic item) {
      if (item is num) {
        result.add(item.toDouble());
      } else if (item is List) {
        for (final child in item) {
          walk(child);
        }
      }
    }

    walk(raw);
    return result;
  }

  static List<double> _softmax(List<double> logits) {
    double maxLogit = logits[0];
    for (int i = 1; i < logits.length; i++) {
      if (logits[i] > maxLogit) maxLogit = logits[i];
    }

    double sumExp = 0.0;
    final exps = List<double>.filled(logits.length, 0.0);
    for (int i = 0; i < logits.length; i++) {
      final v = math.exp(logits[i] - maxLogit);
      exps[i] = v;
      sumExp += v;
    }

    if (sumExp <= 0) return exps;
    for (int i = 0; i < exps.length; i++) {
      exps[i] /= sumExp;
    }
    return exps;
  }

  Future<void> disposeService() async {
    _probabilityHistory.clear();
    await _session?.close();
    _session = null;
    _isLoaded = false;
    _initFuture = null;
  }
}
