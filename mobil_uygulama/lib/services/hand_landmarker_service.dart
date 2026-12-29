import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tek bir el eklem noktasının normalize edilmiş [0.0, 1.0] koordinatı ve güveni.
class HandLandmarkPoint {
  final double x;
  final double y;
  final double confidence;

  const HandLandmarkPoint({
    required this.x,
    required this.y,
    required this.confidence,
  });

  bool get isValid => confidence > 0.15;
}

/// 21 eklem noktasından (MediaPipe 0..20 sırası) oluşan tek bir tespit edilmiş el.
class DetectedHand {
  final List<HandLandmarkPoint> points;

  const DetectedHand({required this.points});

  /// Geçerli eklemleri saran normalize edilmiş [0.0, 1.0] sınırlayıcı kutu.
  Rect? get boundingBox {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    int validCount = 0;

    for (final pt in points) {
      if (!pt.isValid) continue;
      validCount++;
      if (pt.x < minX) minX = pt.x;
      if (pt.y < minY) minY = pt.y;
      if (pt.x > maxX) maxX = pt.x;
      if (pt.y > maxY) maxY = pt.y;
    }

    if (validCount < 2) return null;

    return Rect.fromLTRB(
      minX.clamp(0.0, 1.0),
      minY.clamp(0.0, 1.0),
      maxX.clamp(0.0, 1.0),
      maxY.clamp(0.0, 1.0),
    );
  }
}

/// Tek bir karede tespit edilen tüm eller ve yönlendirilmiş görüntü boyutları.
class HandLandmarksResult {
  final List<DetectedHand> hands;
  final int imageWidth;
  final int imageHeight;

  const HandLandmarksResult({
    required this.hands,
    required this.imageWidth,
    required this.imageHeight,
  });

  static const HandLandmarksResult empty = HandLandmarksResult(
    hands: [],
    imageWidth: 0,
    imageHeight: 0,
  );

  /// MediaPipe 21 eklem kemik bağlantı indeks çiftleri.
  static const List<List<int>> boneConnections = [
    [0, 1], [1, 2], [2, 3], [3, 4],
    [0, 5], [5, 6], [6, 7], [7, 8],
    [0, 9], [9, 10], [10, 11], [11, 12],
    [0, 13], [13, 14], [14, 15], [15, 16],
    [0, 17], [17, 18], [18, 19], [19, 20],
    [5, 9], [9, 13], [13, 17],
  ];

  bool get hasHands => hands.isNotEmpty;
  int get handCount => hands.length;

  /// Tüm elleri saran birleşik normalize [0.0, 1.0] sınırlayıcı kutu.
  Rect? get combinedBoundingBox {
    if (hands.isEmpty) return null;
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;
    bool found = false;

    for (final hand in hands) {
      final box = hand.boundingBox;
      if (box == null) continue;
      found = true;
      minX = math.min(minX, box.left);
      minY = math.min(minY, box.top);
      maxX = math.max(maxX, box.right);
      maxY = math.max(maxY, box.bottom);
    }

    if (!found) return null;
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  /// `backend/app.py` ile birebir uyumlu `[0.0, 1.0]` min-max normalize özellik vektörü.
  /// Tek el: 42 değer, iki el: 84 değer.
  List<double> toNormalizedFeatureVector() {
    if (hands.isEmpty) return const [];

    final xs = <double>[];
    final ys = <double>[];
    for (final hand in hands) {
      for (final pt in hand.points) {
        xs.add(pt.x);
        ys.add(pt.y);
      }
    }

    if (xs.isEmpty) return const [];

    double minX = xs[0];
    double maxX = xs[0];
    double minY = ys[0];
    double maxY = ys[0];
    for (int i = 1; i < xs.length; i++) {
      if (xs[i] < minX) minX = xs[i];
      if (xs[i] > maxX) maxX = xs[i];
      if (ys[i] < minY) minY = ys[i];
      if (ys[i] > maxY) maxY = ys[i];
    }

    final width = (maxX - minX) > 1e-6 ? (maxX - minX) : 1.0;
    final height = (maxY - minY) > 1e-6 ? (maxY - minY) : 1.0;

    final out = <double>[];
    for (int i = 0; i < xs.length; i++) {
      out.add(((xs[i] - minX) / width).clamp(0.0, 1.0));
      out.add(((ys[i] - minY) / height).clamp(0.0, 1.0));
    }
    return out;
  }

  /// `kaggle_train_landmark_mlp.py` içindeki `hands_to_feature_vector` ile
  /// birebir uyumlu 85 boyutlu oran-koruyan `[0.0, 1.0]` özellik vektörü.
  /// Format: `[el1(42), el2(42 veya 0), iki_el_bayragi(1)]`.
  Float32List toLandmarkMlpFeatureVector({bool mirrorHorizontal = false}) {
    final vec = Float32List(85);
    if (hands.isEmpty) return vec;

    final preparedHands = <List<Offset>>[];
    for (final hand in hands.take(2)) {
      if (hand.points.length != 21) continue;

      // Geçerli (confidence > 0.05) noktaların ortalamasını eksik eklem yedeği yap
      double sumX = 0.0;
      double sumY = 0.0;
      int validCount = 0;
      for (final pt in hand.points) {
        if (pt.confidence > 0.05) {
          sumX += pt.x;
          sumY += pt.y;
          validCount++;
        }
      }
      if (validCount == 0) continue;

      final fallbackX = sumX / validCount;
      final fallbackY = sumY / validCount;

      final pts = <Offset>[];
      for (final pt in hand.points) {
        final rawX = pt.confidence > 0.05 ? pt.x : fallbackX;
        final rawY = pt.confidence > 0.05 ? pt.y : fallbackY;
        final x = mirrorHorizontal ? (1.0 - rawX) : rawX;
        pts.add(Offset(x, rawY));
      }
      preparedHands.add(pts);
    }

    if (preparedHands.isEmpty) return vec;

    // Soldan sağa deterministik sıra (bilek x değerine göre)
    preparedHands.sort((a, b) => a.first.dx.compareTo(b.first.dx));

    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (final handPts in preparedHands) {
      for (final pt in handPts) {
        if (pt.dx < minX) minX = pt.dx;
        if (pt.dx > maxX) maxX = pt.dx;
        if (pt.dy < minY) minY = pt.dy;
        if (pt.dy > maxY) maxY = pt.dy;
      }
    }

    final dx = maxX - minX;
    final dy = maxY - minY;
    final scale = math.max(math.max(dx, dy), 1e-6);

    final h1 = preparedHands[0];
    for (int i = 0; i < 21; i++) {
      vec[i * 2] = ((h1[i].dx - minX) / scale).clamp(0.0, 1.0);
      vec[i * 2 + 1] = ((h1[i].dy - minY) / scale).clamp(0.0, 1.0);
    }

    if (preparedHands.length >= 2) {
      final h2 = preparedHands[1];
      for (int i = 0; i < 21; i++) {
        vec[42 + i * 2] = ((h2[i].dx - minX) / scale).clamp(0.0, 1.0);
        vec[42 + i * 2 + 1] = ((h2[i].dy - minY) / scale).clamp(0.0, 1.0);
      }
      vec[84] = 1.0;
    }

    return vec;
  }
}

/// Native iOS Apple Vision el algılayıcı (MediaPipe 21 eklem uyumlu) köprüsü.
class HandLandmarkerService {
  HandLandmarkerService._internal();
  static final HandLandmarkerService instance =
      HandLandmarkerService._internal();

  static const MethodChannel _channel =
      MethodChannel('com.tidasistani.app/hand_landmarker');

  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// BGRA8888 kamera karesinden en fazla 2 el ve her el için 21 eklem noktası tespit eder.
  Future<HandLandmarksResult> detectFromBgra({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) async {
    if (!isSupportedPlatform || bytes.isEmpty || width <= 0 || height <= 0) {
      return HandLandmarksResult.empty;
    }

    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'detectLandmarks',
        {
          'bytes': bytes,
          'width': width,
          'height': height,
          'bytesPerRow': bytesPerRow,
        },
      );

      if (raw == null) return HandLandmarksResult.empty;

      final orientedWidth = (raw['orientedWidth'] as num?)?.toInt() ?? width;
      final orientedHeight = (raw['orientedHeight'] as num?)?.toInt() ?? height;
      final rawHands = raw['hands'] as List<dynamic>? ?? const [];

      final parsedHands = <DetectedHand>[];
      for (final rawHand in rawHands) {
        if (rawHand is! List) continue;
        final points = <HandLandmarkPoint>[];
        for (final rawPt in rawHand) {
          if (rawPt is! Map) continue;
          points.add(
            HandLandmarkPoint(
              x: (rawPt['x'] as num?)?.toDouble() ?? 0.0,
              y: (rawPt['y'] as num?)?.toDouble() ?? 0.0,
              confidence: (rawPt['c'] as num?)?.toDouble() ?? 0.0,
            ),
          );
        }
        if (points.length == 21) {
          parsedHands.add(DetectedHand(points: points));
        }
      }

      return HandLandmarksResult(
        hands: parsedHands,
        imageWidth: orientedWidth,
        imageHeight: orientedHeight,
      );
    } on MissingPluginException {
      return HandLandmarksResult.empty;
    } on PlatformException {
      return HandLandmarksResult.empty;
    } catch (_) {
      return HandLandmarksResult.empty;
    }
  }
}
