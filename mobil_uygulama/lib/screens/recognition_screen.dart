import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';
import '../services/image_converter.dart';
import '../services/onnx_inference_service.dart';
import '../widgets/camera_permission_dialog.dart';

/// Canlı Pratik (Kamera) Ekranı: Gerçek kamera önizlemesi, el rehber karesi ve cihaz içi ONNX tahmini
class RecognitionScreen extends StatefulWidget {
  final bool isActive;

  const RecognitionScreen({super.key, this.isActive = true});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen>
    with WidgetsBindingObserver {
  static const double _cropFraction = 0.72;
  static const Duration _mobileInferenceInterval = Duration(milliseconds: 180);
  static const Duration _webInferenceInterval = Duration(milliseconds: 450);

  final OnnxInferenceService _onnx = OnnxInferenceService.instance;

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitializing = false;
  bool _permissionPermanentlyDenied = false;
  String? _cameraError;
  bool _lastFrontPref = AppState.instance.useFrontCamera;

  Timer? _webFrameTimer;
  bool _isProcessingFrame = false;
  DateTime _lastInferenceAt = DateTime.fromMillisecondsSinceEpoch(0);
  PredictionResult? _latestPrediction;
  int _consecutiveMatches = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppState.instance.addListener(_onAppStateChanged);
    _onnx.initialize();
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initCameraFlow());
    }
  }

  @override
  void didUpdateWidget(covariant RecognitionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _initCameraFlow();
    } else if (oldWidget.isActive && !widget.isActive) {
      _disposeController();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppState.instance.removeListener(_onAppStateChanged);
    _disposeController();
    super.dispose();
  }

  void _onAppStateChanged() {
    final frontPref = AppState.instance.useFrontCamera;
    if (frontPref != _lastFrontPref) {
      _lastFrontPref = frontPref;
      if (widget.isActive && AppState.instance.hasCameraPermission) {
        _startCamera();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _disposeController();
    } else if (state == AppLifecycleState.resumed &&
        AppState.instance.hasCameraPermission) {
      _startCamera();
    }
  }

  Future<void> _disposeController() async {
    _webFrameTimer?.cancel();
    _webFrameTimer = null;
    _isProcessingFrame = false;
    _onnx.resetSmoothing();

    final controller = _controller;
    _controller = null;
    if (controller != null) {
      try {
        if (!kIsWeb && controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (_) {}
      await controller.dispose();
    }
  }

  Future<void> _initCameraFlow() async {
    if (!mounted) return;
    final state = AppState.instance;
    unawaited(_onnx.initialize());

    // Web platformunda permission_handler yerine doğrudan kamera başlatılır
    if (kIsWeb) {
      state.grantCameraPermission();
      await _startCamera();
      return;
    }

    var status = await Permission.camera.status;
    if (!status.isGranted) {
      if (!mounted) return;
      final allow = await CameraPermissionDialog.show(context, state.palette);
      if (allow != true) {
        if (mounted) {
          setState(() {
            _cameraError = 'Canlı pratik için kamera izni gerekiyor.';
          });
        }
        return;
      }
      status = await Permission.camera.request();
    }

    if (status.isGranted) {
      state.grantCameraPermission();
      if (mounted) {
        setState(() {
          _permissionPermanentlyDenied = false;
          _cameraError = null;
        });
      }
      await _startCamera();
    } else {
      if (mounted) {
        setState(() {
          _permissionPermanentlyDenied = status.isPermanentlyDenied;
          _cameraError = status.isPermanentlyDenied
              ? 'Kamera izni kalıcı olarak reddedildi. Ayarlardan açabilirsiniz.'
              : 'Kamera izni verilmedi.';
        });
      }
    }
  }

  Future<void> _startCamera() async {
    if (_isInitializing) return;
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _cameraError = null;
      });
    }

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _cameraError = 'Cihazda kullanılabilir kamera bulunamadı.';
          });
        }
        return;
      }

      final wantFront = AppState.instance.useFrontCamera;
      final preferredDirection =
          wantFront ? CameraLensDirection.front : CameraLensDirection.back;

      final selected = _cameras.firstWhere(
        (c) => c.lensDirection == preferredDirection,
        orElse: () => _cameras.first,
      );

      await _disposeController();

      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: kIsWeb
            ? ImageFormatGroup.jpeg
            : (defaultTargetPlatform == TargetPlatform.iOS
                ? ImageFormatGroup.bgra8888
                : ImageFormatGroup.yuv420),
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
        _latestPrediction = null;
        _consecutiveMatches = 0;
      });

      _startInferenceLoop(controller);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _cameraError = 'Kamera başlatılamadı.';
        });
      }
    }
  }

  void _startInferenceLoop(CameraController controller) {
    _onnx.resetSmoothing();
    if (kIsWeb) {
      _webFrameTimer?.cancel();
      _webFrameTimer = Timer.periodic(_webInferenceInterval, (_) {
        _captureAndPredictWeb();
      });
    } else {
      controller.startImageStream((image) {
        _processMobileCameraImage(image, controller.description);
      });
    }
  }

  Future<void> _captureAndPredictWeb() async {
    final controller = _controller;
    if (!mounted ||
        controller == null ||
        !controller.value.isInitialized ||
        _isProcessingFrame ||
        !_onnx.isLoaded) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      final tensorData = convertEncodedBytesToTensor({
        'bytes': bytes,
        'mirrorHorizontal': false,
        'cropFraction': _cropFraction,
      });

      if (tensorData != null && mounted) {
        final result = await _onnx.predict(
          tensorData,
          confidenceThreshold: AppState.instance.confidenceThreshold,
        );
        _handlePredictionResult(result);
      }
    } catch (_) {
      // Web kare yakalama sırasında geçici hataları yoksay
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _processMobileCameraImage(
    CameraImage image,
    CameraDescription description,
  ) async {
    if (!mounted || _isProcessingFrame || !_onnx.isLoaded) return;

    final now = DateTime.now();
    if (now.difference(_lastInferenceAt) < _mobileInferenceInterval) {
      return;
    }

    _isProcessingFrame = true;
    _lastInferenceAt = now;

    try {
      final isFront = description.lensDirection == CameraLensDirection.front;
      final Map<String, dynamic> params;

      if (image.planes.length == 1) {
        params = {
          'isBgra': true,
          'width': image.width,
          'height': image.height,
          'sensorOrientation': description.sensorOrientation,
          'isFrontCamera': isFront,
          'cropFraction': _cropFraction,
          'bgraBytes': Uint8List.fromList(image.planes[0].bytes),
          'bytesPerRow': image.planes[0].bytesPerRow,
        };
      } else if (image.planes.length >= 3) {
        params = {
          'isBgra': false,
          'width': image.width,
          'height': image.height,
          'sensorOrientation': description.sensorOrientation,
          'isFrontCamera': isFront,
          'cropFraction': _cropFraction,
          'yBytes': Uint8List.fromList(image.planes[0].bytes),
          'uBytes': Uint8List.fromList(image.planes[1].bytes),
          'vBytes': Uint8List.fromList(image.planes[2].bytes),
          'yRowStride': image.planes[0].bytesPerRow,
          'uvRowStride': image.planes[1].bytesPerRow,
          'uvPixelStride': image.planes[1].bytesPerPixel ?? 1,
        };
      } else {
        return;
      }

      final tensorData = await compute(convertCameraFrameToTensorIsolate, params);
      if (tensorData != null && mounted) {
        final result = await _onnx.predict(
          tensorData,
          confidenceThreshold: AppState.instance.confidenceThreshold,
        );
        _handlePredictionResult(result);
      }
    } catch (_) {
      // Kare işleme hatasında akışı durdurma
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _handlePredictionResult(PredictionResult? result) {
    if (!mounted || result == null) return;
    final state = AppState.instance;
    final target = state.activeLetter;

    if (result.meetsThreshold && result.letter == target) {
      _consecutiveMatches++;
      if (_consecutiveMatches >= 2) {
        state.markLetterLearned(target, accuracy: result.confidencePercent);
      }
    } else {
      _consecutiveMatches = 0;
    }

    setState(() {
      _latestPrediction = result;
    });
  }

  void _stepLetter(int delta) {
    final state = AppState.instance;
    const list = LetterInfo.alphabets;
    final idx = list.indexOf(state.activeLetter);
    final nextIdx = (idx + delta) % list.length;
    state.setActiveLetter(list[nextIdx < 0 ? list.length - 1 : nextIdx]);
    _onnx.resetSmoothing();
    setState(() {
      _latestPrediction = null;
      _consecutiveMatches = 0;
    });
  }

  void _showReferenceModal(
    BuildContext context,
    AppPalette p,
    LetterInfo info,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${info.letter} Harfi · Referans',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(ctx).pop(),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: p.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close, size: 16, color: p.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                height: 170,
                decoration: BoxDecoration(
                  color: p.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                ),
                child: info.assetPath != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(info.assetPath!, fit: BoxFit.contain),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            info.letter,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Referans El Görseli',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                info.tip,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.45, color: p.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.instance, _onnx]),
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;
        final target = state.activeLetter;
        final info = state.getGuide(target);
        final controller = _controller;
        final isPreviewReady =
            controller != null && controller.value.isInitialized;
        final prediction = _latestPrediction;
        final isMatched = prediction != null &&
            prediction.meetsThreshold &&
            prediction.letter == target;

        return Container(
          color: p.cameraBg,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Arka Planda Gerçek Kamera Önizlemesi
              if (isPreviewReady)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.previewSize?.height ?? 720,
                    height: controller.value.previewSize?.width ?? 1280,
                    child: CameraPreview(controller),
                  ),
                ),

              // Okunabilirlik için hafif koyu katman
              Container(color: Colors.black.withValues(alpha: 0.25)),

              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Üst Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Hedef: ',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                  TextSpan(
                                    text: target,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              _circleAction(
                                icon: Icons.help_outline,
                                onTap: () =>
                                    _showReferenceModal(context, p, info),
                              ),
                              const SizedBox(width: 8),
                              _circleAction(
                                icon: Icons.cameraswitch_outlined,
                                onTap: () => state.setUseFrontCamera(
                                  !state.useFrontCamera,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Merkezdeki Kare El Rehber Alanı (Sağa/sola kaydırarak harf geçişi)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: (details) {
                          final v = details.primaryVelocity ?? 0;
                          if (v < -250) {
                            _stepLetter(1);
                          } else if (v > 250) {
                            _stepLetter(-1);
                          }
                        },
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final boxSize = math.min(
                                  constraints.maxWidth,
                                  constraints.maxHeight,
                                ) *
                                _cropFraction;

                            return Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: boxSize,
                                    height: boxSize,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: isMatched
                                            ? const Color(0xFF6EE7B7)
                                            : Colors.white
                                                .withValues(alpha: 0.72),
                                        width: isMatched ? 3 : 2,
                                      ),
                                      color: isMatched
                                          ? const Color(0xFF6EE7B7)
                                              .withValues(alpha: 0.10)
                                          : Colors.transparent,
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.all(16),
                                    child: _buildFrameOverlay(
                                      isPreviewReady,
                                      isMatched,
                                      target,
                                    ),
                                  ),
                                  if (isPreviewReady && _cameraError == null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        isMatched
                                            ? 'Harika! $target harfi doğrulandı'
                                            : 'Elinizi bu karenin içine yerleştirin',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isMatched
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: isMatched
                                              ? const Color(0xFF6EE7B7)
                                              : Colors.white
                                                  .withValues(alpha: 0.78),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // Alt Algılama Özet Kartı
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ALGILANAN (CİHAZ İÇİ)',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 0.6,
                                  color: Colors.white.withValues(alpha: 0.68),
                                ),
                              ),
                              const SizedBox(height: 2),
                              _buildPredictionReadout(
                                isPreviewReady: isPreviewReady,
                                prediction: prediction,
                                isMatched: isMatched,
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              _stepButton(
                                Icons.chevron_left,
                                () => _stepLetter(-1),
                              ),
                              const SizedBox(width: 8),
                              _stepButton(
                                Icons.chevron_right,
                                () => _stepLetter(1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPredictionReadout({
    required bool isPreviewReady,
    required PredictionResult? prediction,
    required bool isMatched,
  }) {
    if (!isPreviewReady) {
      return Text(
        'Kamera hazır değil',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.75),
        ),
      );
    }

    if (_onnx.errorMessage != null) {
      return Text(
        'Model yükleme hatası',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.redAccent.shade100,
        ),
      );
    }

    if (!_onnx.isLoaded) {
      return Text(
        'ONNX model yükleniyor...',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      );
    }

    if (prediction == null) {
      return Text(
        'El bekleniyor...',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      );
    }

    final displayChar = prediction.meetsThreshold ? prediction.letter : '-';
    final color = isMatched
        ? const Color(0xFF6EE7B7)
        : (prediction.meetsThreshold
            ? Colors.amberAccent
            : Colors.white.withValues(alpha: 0.65));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          displayChar,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          prediction.meetsThreshold
              ? '%${prediction.confidencePercent} güven'
              : 'Düşük güven (%${prediction.confidencePercent})',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildFrameOverlay(
    bool isPreviewReady,
    bool isMatched,
    String target,
  ) {
    if (_isInitializing) {
      return const CircularProgressIndicator(color: Colors.white, strokeWidth: 2);
    }
    if (_cameraError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _cameraError!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _permissionPermanentlyDenied
                ? openAppSettings
                : _initCameraFlow,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _permissionPermanentlyDenied ? 'Ayarları Aç' : 'Tekrar Dene',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      );
    }
    if (isPreviewReady && isMatched) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '$target ✓',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF6EE7B7),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _circleAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: Colors.white),
      ),
    );
  }
}
