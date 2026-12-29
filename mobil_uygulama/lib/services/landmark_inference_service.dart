import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'hand_landmarker_service.dart';
import 'onnx_inference_service.dart';

/// 21-eklem (85 özellikli) Residual MLP ONNX tahmin servisi.
///
/// `assets/models/tid_landmark_mlp.onnx` ve `assets/models/landmark_labels.json`
/// dosyalarını yükler; sağ/sol el ve ayna bağımsızlığı için orijinal + yatay
/// aynalanmış vektör olasılıklarının ortalamasını (TTA) alır.
class LandmarkInferenceService extends ChangeNotifier {
  static final LandmarkInferenceService instance =
      LandmarkInferenceService._internal();
  LandmarkInferenceService._internal();

  static const String modelAssetPath = 'assets/models/tid_landmark_mlp.onnx';
  static const String labelsAssetPath = 'assets/models/landmark_labels.json';
  static const String inputName = 'input';
  static const String outputName = 'output';
  static const int defaultFeatureDim = 85;
  static const int smoothingWindowSize = 4;

  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _session;
  List<String> _labels = const [];
  int _featureDim = defaultFeatureDim;

  bool _isLoading = false;
  bool _isLoaded = false;
  String? _errorMessage;

  final List<List<double>> _probabilityHistory = [];
  Future<void>? _initFuture;

  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;
  int get classCount => _labels.length;
  int get featureDim => _featureDim;
  List<String> get labels => List.unmodifiable(_labels);

  /// Modeli ve etiket haritasını bir kez yükler.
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
      final rawJson = await rootBundle.loadString(labelsAssetPath);
      final Map<String, dynamic> decoded =
          jsonDecode(rawJson) as Map<String, dynamic>;

      _featureDim = (decoded['feature_dim'] as num?)?.toInt() ??
          defaultFeatureDim;

      final Map<String, dynamic> labelsMap =
          (decoded['labels'] as Map<String, dynamic>?) ?? decoded;

      final sortedKeys = labelsMap.keys.toList()
        ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
      _labels = [
        for (final key in sortedKeys) labelsMap[key].toString(),
      ];

      _session = await _ort.createSessionFromAsset(modelAssetPath);
      _isLoaded = true;
      _errorMessage = null;
    } catch (e) {
      _isLoaded = false;
      _session = null;
      _errorMessage = 'Landmark modeli yüklenemedi: $e';
      _initFuture = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tespit edilen el eklemleri üzerinde ayna ortalamalı (TTA) tahmin üretir.
  Future<PredictionResult?> predictFromLandmarks(
    HandLandmarksResult landmarks, {
    double confidenceThreshold = 0.55,
    bool useSmoothing = true,
  }) async {
    if (!landmarks.hasHands) return null;

    if (!_isLoaded || _session == null) {
      final ok = await initialize();
      if (!ok || _session == null) return null;
    }

    final origVec =
        landmarks.toLandmarkMlpFeatureVector(mirrorHorizontal: false);
    final mirrorVec =
        landmarks.toLandmarkMlpFeatureVector(mirrorHorizontal: true);

    if (origVec.length != _featureDim || mirrorVec.length != _featureDim) {
      return null;
    }

    final origProbs = await _inferProbabilities(origVec);
    final mirrorProbs = await _inferProbabilities(mirrorVec);

    List<double>? combined;
    if (origProbs != null && mirrorProbs != null) {
      combined = List<double>.generate(
        origProbs.length,
        (i) => (origProbs[i] + mirrorProbs[i]) / 2.0,
      );
    } else {
      combined = origProbs ?? mirrorProbs;
    }

    if (combined == null || combined.isEmpty) return null;

    final scores = useSmoothing ? _applySmoothing(combined) : combined;

    int bestIndex = 0;
    double bestScore = scores[0];
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > bestScore) {
        bestScore = scores[i];
        bestIndex = i;
      }
    }

    final topPredictions =
        OnnxInferenceService.buildTopPredictions(_labels, scores, topK: 3);

    return PredictionResult(
      letter: _labels[bestIndex],
      confidence: bestScore,
      meetsThreshold: bestScore >= confidenceThreshold,
      topPredictions: topPredictions,
    );
  }

  Future<List<double>?> _inferProbabilities(Float32List featureVector) async {
    OrtValue? inputTensor;
    Map<String, OrtValue>? outputs;

    try {
      inputTensor = await OrtValue.fromList(
        featureVector,
        [1, _featureDim],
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
      debugPrint('Landmark ONNX tahmin hatası: $e');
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

    final count = _probabilityHistory.length;
    final classes = current.length;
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
