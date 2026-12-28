import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Modelin beklediği giriş boyutu (MobileNetV2: 224x224)
const int kModelInputSize = 224;

/// ImageNet kanal ortalamaları ve standart sapmaları (RGB sırası)
const List<double> _mean = [0.485, 0.456, 0.406];
const List<double> _std = [0.229, 0.224, 0.225];

/// Merkezdeki kare rehber alanı kırpar, 224x224 boyutuna ölçekler ve
/// ImageNet normalizasyonlu [1, 3, 224, 224] (NCHW) Float32List tensörüne çevirir.
Float32List imageToNchwTensor(
  img.Image source, {
  double cropFraction = 0.72,
  bool mirrorHorizontal = false,
}) {
  final resized = _cropAndResizeToModelInput(source, cropFraction: cropFraction);
  return _resizedImageToNchwTensor(resized, mirrorHorizontal: mirrorHorizontal);
}

img.Image _cropAndResizeToModelInput(
  img.Image source, {
  double cropFraction = 0.72,
}) {
  final int minSide = source.width < source.height ? source.width : source.height;
  final int cropSize =
      (minSide * cropFraction.clamp(0.3, 1.0)).round().clamp(1, minSide);
  final int offsetX = (source.width - cropSize) ~/ 2;
  final int offsetY = (source.height - cropSize) ~/ 2;

  final cropped = img.copyCrop(
    source,
    x: offsetX,
    y: offsetY,
    width: cropSize,
    height: cropSize,
  );

  return (cropped.width == kModelInputSize && cropped.height == kModelInputSize)
      ? cropped
      : img.copyResize(
          cropped,
          width: kModelInputSize,
          height: kModelInputSize,
          interpolation: img.Interpolation.linear,
        );
}

Float32List _resizedImageToNchwTensor(
  img.Image resized, {
  bool mirrorHorizontal = false,
}) {
  const int channelStride = kModelInputSize * kModelInputSize;
  final tensor = Float32List(3 * channelStride);

  for (int y = 0; y < kModelInputSize; y++) {
    final int rowOffset = y * kModelInputSize;
    for (int x = 0; x < kModelInputSize; x++) {
      final int srcX = mirrorHorizontal ? (kModelInputSize - 1 - x) : x;
      final pixel = resized.getPixel(srcX, y);
      final int idx = rowOffset + x;

      final double r = pixel.r / 255.0;
      final double g = pixel.g / 255.0;
      final double b = pixel.b / 255.0;

      tensor[idx] = (r - _mean[0]) / _std[0];
      tensor[channelStride + idx] = (g - _mean[1]) / _std[1];
      tensor[2 * channelStride + idx] = (b - _mean[2]) / _std[2];
    }
  }

  return tensor;
}

/// Web veya dosya/bayt tabanlı kamera karelerini (JPEG/PNG)
/// [1, 3, 224, 224] NCHW Float32List tensörüne dönüştürür.
Float32List? convertEncodedBytesToTensor(Map<String, dynamic> params) {
  final candidates = convertEncodedBytesToTensorCandidates({
    ...params,
    'includeMirroredCandidate': false,
  });
  if (candidates == null || candidates.isEmpty) return null;
  return candidates.first;
}

/// Kodlanmış kamera fotoğrafını tek decode ile kırpıp 224x224 NCHW tensör(ler)ine
/// dönüştürür.
///
/// - `mirrorHorizontal`: Birincil tensörün yatay aynalanıp aynalanmayacağı
///   (ön kamera için `true` önerilir).
/// - `includeMirroredCandidate`: `true` ise cihazlar arası ön kamera aynalama
///   farklarını (bazı Android/iOS cihazların aynalı/aynasız kayıt farkı)
///   gidermek için karşıt yönlü ikinci bir tensör de döndürür.
List<Float32List>? convertEncodedBytesToTensorCandidates(
  Map<String, dynamic> params,
) {
  try {
    final Uint8List bytes = params['bytes'] as Uint8List;
    final bool mirrorHorizontal = params['mirrorHorizontal'] as bool? ?? false;
    final bool includeMirroredCandidate =
        params['includeMirroredCandidate'] as bool? ?? false;
    final double cropFraction = params['cropFraction'] as double? ?? 0.72;

    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    final baked = img.bakeOrientation(decoded);
    final resized = _cropAndResizeToModelInput(
      baked,
      cropFraction: cropFraction,
    );

    final primary = _resizedImageToNchwTensor(
      resized,
      mirrorHorizontal: mirrorHorizontal,
    );

    if (!includeMirroredCandidate) {
      return [primary];
    }

    final alternate = _resizedImageToNchwTensor(
      resized,
      mirrorHorizontal: !mirrorHorizontal,
    );
    return [primary, alternate];
  } catch (_) {
    return null;
  }
}

/// Arka plan Isolate içinde mobil kamera karesini (YUV420 veya BGRA8888)
/// kırpıp [1, 3, 224, 224] NCHW Float32List tensörüne dönüştürür.
Float32List? convertCameraFrameToTensorIsolate(Map<String, dynamic> params) {
  try {
    final int width = params['width'] as int;
    final int height = params['height'] as int;
    final int sensorOrientation = params['sensorOrientation'] as int? ?? 0;
    final bool isFrontCamera = params['isFrontCamera'] as bool? ?? true;
    final double cropFraction = params['cropFraction'] as double? ?? 0.72;
    final bool isBgra = params['isBgra'] as bool? ?? false;

    late img.Image rgbImage;

    if (isBgra) {
      final Uint8List bgraBytes = params['bgraBytes'] as Uint8List;
      final int bytesPerRow = params['bytesPerRow'] as int;
      rgbImage = _bgraToImage(bgraBytes, width, height, bytesPerRow);
    } else {
      final Uint8List yBytes = params['yBytes'] as Uint8List;
      final Uint8List uBytes = params['uBytes'] as Uint8List;
      final Uint8List vBytes = params['vBytes'] as Uint8List;
      final int yRowStride = params['yRowStride'] as int;
      final int uvRowStride = params['uvRowStride'] as int;
      final int uvPixelStride = params['uvPixelStride'] as int;
      rgbImage = _yuv420ToImage(
        yBytes: yBytes,
        uBytes: uBytes,
        vBytes: vBytes,
        width: width,
        height: height,
        yRowStride: yRowStride,
        uvRowStride: uvRowStride,
        uvPixelStride: uvPixelStride,
      );
    }

    img.Image oriented = sensorOrientation != 0
        ? img.copyRotate(rgbImage, angle: sensorOrientation)
        : rgbImage;

    if (isFrontCamera) {
      oriented = img.flipHorizontal(oriented);
    }

    return imageToNchwTensor(oriented, cropFraction: cropFraction);
  } catch (_) {
    return null;
  }
}

/// Canlı kamera karesinden tespit edilen el sınırlayıcı kutusunu kenar payıyla
/// kare olarak kırpar ve `[1, 3, 224, 224]` NCHW tensör aday(lar)ına çevirir.
List<Float32List>? convertLiveFrameToHandCropTensorCandidates(
  Map<String, dynamic> params,
) {
  try {
    final bool isBgra = params['isBgra'] as bool? ?? false;
    final int width = params['width'] as int;
    final int height = params['height'] as int;
    final int sensorOrientation = params['sensorOrientation'] as int? ?? 0;
    final double boxLeft = (params['boxLeft'] as double? ?? 0.1).clamp(0.0, 1.0);
    final double boxTop = (params['boxTop'] as double? ?? 0.1).clamp(0.0, 1.0);
    final double boxRight =
        (params['boxRight'] as double? ?? 0.9).clamp(0.0, 1.0);
    final double boxBottom =
        (params['boxBottom'] as double? ?? 0.9).clamp(0.0, 1.0);
    final double paddingRatio = params['paddingRatio'] as double? ?? 0.32;
    final bool includeMirroredCandidate =
        params['includeMirroredCandidate'] as bool? ?? true;

    late img.Image rgbImage;
    if (isBgra) {
      final Uint8List bgraBytes = params['bgraBytes'] as Uint8List;
      final int bytesPerRow = params['bytesPerRow'] as int;
      rgbImage = _bgraToImage(bgraBytes, width, height, bytesPerRow);
    } else {
      final Uint8List yBytes = params['yBytes'] as Uint8List;
      final Uint8List uBytes = params['uBytes'] as Uint8List;
      final Uint8List vBytes = params['vBytes'] as Uint8List;
      final int yRowStride = params['yRowStride'] as int;
      final int uvRowStride = params['uvRowStride'] as int;
      final int uvPixelStride = params['uvPixelStride'] as int;
      rgbImage = _yuv420ToImage(
        yBytes: yBytes,
        uBytes: uBytes,
        vBytes: vBytes,
        width: width,
        height: height,
        yRowStride: yRowStride,
        uvRowStride: uvRowStride,
        uvPixelStride: uvPixelStride,
      );
    }

    final img.Image oriented;
    if (isBgra) {
      // iOS HandLandmarkerChannel ile aynı dikey yönelim (.right == 90 derece saat yönü)
      oriented = width > height ? img.copyRotate(rgbImage, angle: 90) : rgbImage;
    } else {
      oriented = sensorOrientation != 0
          ? img.copyRotate(rgbImage, angle: sensorOrientation)
          : rgbImage;
    }

    final int ow = oriented.width;
    final int oh = oriented.height;
    final int minDim = ow < oh ? ow : oh;

    final double leftPx = boxLeft * ow;
    final double topPx = boxTop * oh;
    final double rightPx = boxRight * ow;
    final double bottomPx = boxBottom * oh;

    final double boxW = (rightPx - leftPx).abs();
    final double boxH = (bottomPx - topPx).abs();
    final double baseSide = boxW > boxH ? boxW : boxH;
    final int rawSide = (baseSide * (1.0 + paddingRatio * 2.0)).round();
    final int cropSide = rawSide.clamp(1, minDim);

    final double centerX = (leftPx + rightPx) / 2.0;
    final double centerY = (topPx + bottomPx) / 2.0;

    final int offsetX =
        (centerX - cropSide / 2.0).round().clamp(0, ow - cropSide);
    final int offsetY =
        (centerY - cropSide / 2.0).round().clamp(0, oh - cropSide);

    final cropped = img.copyCrop(
      oriented,
      x: offsetX,
      y: offsetY,
      width: cropSide,
      height: cropSide,
    );

    final resized = (cropped.width == kModelInputSize &&
            cropped.height == kModelInputSize)
        ? cropped
        : img.copyResize(
            cropped,
            width: kModelInputSize,
            height: kModelInputSize,
            interpolation: img.Interpolation.linear,
          );

    final primary = _resizedImageToNchwTensor(resized, mirrorHorizontal: false);
    if (!includeMirroredCandidate) {
      return [primary];
    }

    final mirrored = _resizedImageToNchwTensor(resized, mirrorHorizontal: true);
    return [primary, mirrored];
  } catch (_) {
    return null;
  }
}

img.Image _bgraToImage(
  Uint8List bytes,
  int width,
  int height,
  int bytesPerRow,
) {
  final image = img.Image(width: width, height: height);
  for (int y = 0; y < height; y++) {
    final int rowStart = y * bytesPerRow;
    for (int x = 0; x < width; x++) {
      final int offset = rowStart + x * 4;
      final int b = bytes[offset];
      final int g = bytes[offset + 1];
      final int r = bytes[offset + 2];
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  return image;
}

img.Image _yuv420ToImage({
  required Uint8List yBytes,
  required Uint8List uBytes,
  required Uint8List vBytes,
  required int width,
  required int height,
  required int yRowStride,
  required int uvRowStride,
  required int uvPixelStride,
}) {
  final image = img.Image(width: width, height: height);

  for (int y = 0; y < height; y++) {
    final int yRowOffset = y * yRowStride;
    final int uvRowOffset = (y >> 1) * uvRowStride;
    for (int x = 0; x < width; x++) {
      final int yIndex = yRowOffset + x;
      final int uvIndex = uvRowOffset + (x >> 1) * uvPixelStride;

      final int yp = yBytes[yIndex];
      final int up = uBytes[uvIndex];
      final int vp = vBytes[uvIndex];

      final int r = (yp + 1.402 * (vp - 128)).round().clamp(0, 255);
      final int g = (yp - 0.344136 * (up - 128) - 0.714136 * (vp - 128))
          .round()
          .clamp(0, 255);
      final int b = (yp + 1.772 * (up - 128)).round().clamp(0, 255);

      image.setPixelRgb(x, y, r, g, b);
    }
  }

  return image;
}
