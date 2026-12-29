import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../models/word_practice.dart';
import '../providers/app_state.dart';
import '../services/hand_landmarker_service.dart';
import '../services/image_converter.dart';
import '../services/landmark_inference_service.dart';
import '../services/onnx_inference_service.dart';
import '../services/temp_file_cleaner.dart';
import '../widgets/camera_permission_dialog.dart';
import '../widgets/hand_skeleton_overlay.dart';

/// Kamera pratik ekranının çalışma modu (Fotoğraf / MediaPipe Canlı Mod zemini)
enum _PracticeCaptureMode { photo, live }

/// Canlı Pratik (Kamera) Ekranı: Kullanıcı el fotoğrafı çeker, cihaz içi ONNX modeli tahmin üretir
class RecognitionScreen extends StatefulWidget {
  final bool isActive;

  const RecognitionScreen({super.key, this.isActive = true});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen>
    with WidgetsBindingObserver {
  static const double _cropFraction = 0.86;

  final OnnxInferenceService _onnx = OnnxInferenceService.instance;
  final LandmarkInferenceService _landmarkOnnx =
      LandmarkInferenceService.instance;

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitializing = false;
  bool _permissionPermanentlyDenied = false;
  String? _cameraError;
  bool _lastFrontPref = AppState.instance.useFrontCamera;

  bool _isPredicting = false;
  PredictionResult? _latestPrediction;
  String? _predictionError;

  int _selectedDelaySeconds = 3;
  int? _countdownRemaining;
  Timer? _countdownTimer;
  bool _showMiniGuide = true;
  late _PracticeCaptureMode _captureMode =
      HandLandmarkerService.instance.isSupportedPlatform
          ? _PracticeCaptureMode.live
          : _PracticeCaptureMode.photo;
  String? _wordStepBanner;

  // Canlı 21-eklem el takibi ve sabit tutma (hold-to-confirm) durumu
  bool _isStreaming = false;
  bool _isProcessingLiveFrame = false;
  DateTime _lastLandmarkAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastLiveClassifyAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _nextAutoAdvanceAllowedAt = DateTime.fromMillisecondsSinceEpoch(0);
  HandLandmarksResult _liveLandmarks = HandLandmarksResult.empty;
  DateTime? _holdStartedAt;
  double _holdProgress = 0.0;
  bool _liveHoldConfirmed = false;
  Timer? _autoAdvanceTimer;
  static const Duration _landmarkThrottle = Duration(milliseconds: 120);
  static const Duration _classifyThrottle = Duration(milliseconds: 150);
  static const Duration _holdConfirmDuration = Duration(milliseconds: 1200);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppState.instance.addListener(_onAppStateChanged);
    _onnx.initialize();
    _landmarkOnnx.initialize();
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
    _cancelCountdown(notify: false);
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    _isPredicting = false;
    _resetLiveState(notify: false);
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        try {
          await controller.stopImageStream();
        } catch (_) {}
      }
      _isStreaming = false;
      await controller.dispose();
    }
  }

  void _resetLiveState({bool notify = true}) {
    _liveLandmarks = HandLandmarksResult.empty;
    _holdStartedAt = null;
    _holdProgress = 0.0;
    _liveHoldConfirmed = false;
    _onnx.resetSmoothing();
    _landmarkOnnx.resetSmoothing();
    if (notify && mounted) {
      setState(() {});
    }
  }

  Future<void> _startLiveStream() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isStreaming ||
        controller.value.isStreamingImages ||
        !HandLandmarkerService.instance.isSupportedPlatform) {
      return;
    }

    try {
      _isStreaming = true;
      await controller.startImageStream(_onLiveCameraFrame);
    } catch (_) {
      _isStreaming = false;
    }
  }

  Future<void> _stopLiveStream() async {
    final controller = _controller;
    _isStreaming = false;
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } catch (_) {}
    }
    _resetLiveState(notify: false);
  }

  Future<void> _onLiveCameraFrame(CameraImage image) async {
    if (_captureMode != _PracticeCaptureMode.live ||
        _isProcessingLiveFrame ||
        !mounted ||
        !widget.isActive) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastLandmarkAt) < _landmarkThrottle) {
      return;
    }
    _lastLandmarkAt = now;

    if (image.planes.isEmpty) return;

    _isProcessingLiveFrame = true;
    try {
      final plane = image.planes.first;
      final landmarks = await HandLandmarkerService.instance.detectFromBgra(
        bytes: plane.bytes,
        width: image.width,
        height: image.height,
        bytesPerRow: plane.bytesPerRow,
      );

      if (!mounted || _captureMode != _PracticeCaptureMode.live) {
        return;
      }

      if (!landmarks.hasHands) {
        final hadData = _liveLandmarks.hasHands ||
            _holdProgress > 0 ||
            _latestPrediction != null;
        _liveLandmarks = HandLandmarksResult.empty;
        _holdStartedAt = null;
        _holdProgress = 0.0;
        _liveHoldConfirmed = false;
        _latestPrediction = null;
        _onnx.resetSmoothing();
        _landmarkOnnx.resetSmoothing();
        if (hadData) {
          setState(() {});
        }
        return;
      }

      _liveLandmarks = landmarks;

      final canClassify =
          now.isAfter(_nextAutoAdvanceAllowedAt) &&
          now.difference(_lastLiveClassifyAt) >= _classifyThrottle &&
          !_liveHoldConfirmed;

      if (!canClassify) {
        setState(() {});
        return;
      }

      final box = landmarks.combinedBoundingBox;
      if (box == null) {
        setState(() {});
        return;
      }

      _lastLiveClassifyAt = now;

      if (!_landmarkOnnx.isLoaded) {
        final ok = await _landmarkOnnx.initialize();
        if (!ok || !mounted) return;
      }

      final state = AppState.instance;
      final result = await _landmarkOnnx.predictFromLandmarks(
        landmarks,
        confidenceThreshold: state.confidenceThreshold,
        useSmoothing: true,
      );

      if (!mounted ||
          _captureMode != _PracticeCaptureMode.live ||
          result == null) {
        return;
      }

      final target = state.activeLetter;
      final matched = result.meetsThreshold && result.letter == target;
      _latestPrediction = result;
      _predictionError = null;

      if (!matched) {
        _holdStartedAt = null;
        _holdProgress = 0.0;
        setState(() {});
        return;
      }

      _holdStartedAt ??= DateTime.now();
      final elapsedMs =
          DateTime.now().difference(_holdStartedAt!).inMilliseconds;
      _holdProgress =
          (elapsedMs / _holdConfirmDuration.inMilliseconds).clamp(0.0, 1.0);

      if (_holdProgress < 1.0) {
        setState(() {});
        return;
      }

      // Sabit tutma tamamlandı: haptic + öğrenildi + kelime/harf geçişi
      _liveHoldConfirmed = true;
      _nextAutoAdvanceAllowedAt =
          DateTime.now().add(const Duration(milliseconds: 1500));
      state.markLetterLearned(target, accuracy: result.confidencePercent);
      HapticFeedback.mediumImpact();

      if (state.isWordPracticeActive) {
        final challenge = state.activeWordChallenge!;
        final completed = state.recordWordLetterSuccess(
          accuracy: result.confidencePercent,
        );
        if (completed) {
          final scores = List<int>.from(state.wordLetterScores);
          final avg = state.wordAverageAccuracy;
          _holdStartedAt = null;
          _holdProgress = 0.0;
          _liveHoldConfirmed = false;
          _wordStepBanner = null;
          setState(() {});
          _showWordCompletedDialog(
            context,
            state.palette,
            challenge,
            scores,
            avg,
          );
          return;
        }
        _wordStepBanner =
            '$target doğru (%${result.confidencePercent}) · Sıradaki: ${state.activeLetter}';
        _holdStartedAt = null;
        _holdProgress = 0.0;
        _liveHoldConfirmed = false;
        _latestPrediction = null;
        _onnx.resetSmoothing();
        _landmarkOnnx.resetSmoothing();
        setState(() {});
        return;
      }

      setState(() {});
      _autoAdvanceTimer?.cancel();
      _autoAdvanceTimer = Timer(const Duration(milliseconds: 900), () {
        if (!mounted || _captureMode != _PracticeCaptureMode.live) return;
        _holdStartedAt = null;
        _holdProgress = 0.0;
        _liveHoldConfirmed = false;
        _stepLetter(1);
      });
    } catch (_) {
      // Canlı kare işleme hatası akışı kesmeden yoksayılır
    } finally {
      _isProcessingLiveFrame = false;
    }
  }

  Future<void> _initCameraFlow() async {
    if (!mounted) return;
    final state = AppState.instance;
    unawaited(_onnx.initialize());
    unawaited(_landmarkOnnx.initialize());

    // Web platformunda permission_handler yerine doğrudan kamera başlatılır
    if (kIsWeb) {
      state.grantCameraPermission();
      await _startCamera();
      return;
    }

    var status = await Permission.camera.status;
    if (status.isRestricted) {
      if (mounted) {
        setState(() {
          _permissionPermanentlyDenied = true;
          _cameraError =
              'Kamera erişimi cihaz kısıtlamaları tarafından engellenmiş.';
        });
      }
      return;
    }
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

      final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup:
            isIos ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      if (isIos) {
        try {
          await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
        } catch (_) {}
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
        _latestPrediction = null;
        _predictionError = null;
      });
      if (_captureMode == _PracticeCaptureMode.live) {
        unawaited(_startLiveStream());
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _cameraError = 'Kamera başlatılamadı.';
        });
      }
    }
  }

  /// Kullanıcının çektiği el fotoğrafını kırpıp ONNX modeline gönderir.
  Future<void> _captureAndPredict() async {
    final controller = _controller;
    if (_isPredicting ||
        controller == null ||
        !controller.value.isInitialized) {
      return;
    }

    setState(() {
      _isPredicting = true;
      _predictionError = null;
    });

    try {
      if (!_onnx.isLoaded) {
        final ok = await _onnx.initialize();
        if (!ok) {
          if (mounted) {
            setState(() {
              _isPredicting = false;
              _predictionError = _onnx.errorMessage ?? 'Model yüklenemedi.';
            });
          }
          return;
        }
      }

      final photo = await controller.takePicture();
      final Uint8List bytes;
      try {
        bytes = await photo.readAsBytes();
      } finally {
        unawaited(deleteTempFile(photo.path));
      }

      final isFrontCamera =
          controller.description.lensDirection == CameraLensDirection.front;

      final params = {
        'bytes': bytes,
        'mirrorHorizontal': isFrontCamera,
        'includeMirroredCandidate': isFrontCamera,
        'cropFraction': _cropFraction,
      };

      final tensorCandidates = kIsWeb
          ? convertEncodedBytesToTensorCandidates(params)
          : await compute(convertEncodedBytesToTensorCandidates, params);

      if (!mounted) return;

      if (tensorCandidates == null || tensorCandidates.isEmpty) {
        setState(() {
          _isPredicting = false;
          _predictionError = 'Fotoğraf işlenemedi, tekrar deneyin.';
        });
        return;
      }

      final state = AppState.instance;
      final result = await _onnx.predictBest(
        tensorCandidates,
        confidenceThreshold: state.confidenceThreshold,
        useSmoothing: false,
      );

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _isPredicting = false;
          _predictionError = 'Tahmin üretilemedi, tekrar deneyin.';
        });
        return;
      }

      final target = state.activeLetter;
      final matched = result.meetsThreshold && result.letter == target;
      if (matched) {
        state.markLetterLearned(target, accuracy: result.confidencePercent);
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }

      if (matched && state.isWordPracticeActive) {
        final challenge = state.activeWordChallenge!;
        final completed = state.recordWordLetterSuccess(
          accuracy: result.confidencePercent,
        );

        if (completed) {
          final scores = List<int>.from(state.wordLetterScores);
          final avg = state.wordAverageAccuracy;
          setState(() {
            _isPredicting = false;
            _latestPrediction = result;
            _predictionError = null;
            _wordStepBanner = null;
          });
          if (mounted) {
            _showWordCompletedDialog(
              context,
              state.palette,
              challenge,
              scores,
              avg,
            );
          }
          return;
        }

        setState(() {
          _isPredicting = false;
          _latestPrediction = null;
          _predictionError = null;
          _wordStepBanner =
              '$target doğru (%${result.confidencePercent}) · Sıradaki: ${state.activeLetter}';
        });
        return;
      }

      setState(() {
        _isPredicting = false;
        _latestPrediction = result;
        _predictionError = null;
        if (!matched) {
          _wordStepBanner = null;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPredicting = false;
          _predictionError = 'Fotoğraf çekilirken bir hata oluştu.';
        });
      }
    }
  }

  void _cancelCountdown({bool notify = true}) {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (notify && mounted) {
      setState(() {
        _countdownRemaining = null;
      });
    } else {
      _countdownRemaining = null;
    }
  }

  void _onCapturePressed() {
    if (_isPredicting) return;
    if (_countdownRemaining != null) {
      _cancelCountdown();
      return;
    }

    if (_selectedDelaySeconds == 0) {
      _captureAndPredict();
      return;
    }

    setState(() {
      _predictionError = null;
      _countdownRemaining = _selectedDelaySeconds;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final current = _countdownRemaining ?? 0;
      if (current <= 1) {
        timer.cancel();
        _countdownTimer = null;
        setState(() {
          _countdownRemaining = null;
        });
        _captureAndPredict();
      } else {
        setState(() {
          _countdownRemaining = current - 1;
        });
      }
    });
  }

  void _selectLetter(String letter) {
    _cancelCountdown(notify: false);
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    final state = AppState.instance;
    if (state.isWordPracticeActive) {
      state.exitWordPractice();
    }
    state.setActiveLetter(letter);
    setState(() {
      _latestPrediction = null;
      _predictionError = null;
      _wordStepBanner = null;
      _holdStartedAt = null;
      _holdProgress = 0.0;
      _liveHoldConfirmed = false;
    });
    _onnx.resetSmoothing();
    _landmarkOnnx.resetSmoothing();
  }

  void _showWordCompletedDialog(
    BuildContext context,
    AppPalette p,
    WordChallenge challenge,
    List<int> scores,
    int avgAccuracy,
  ) {
    final bonusXp = challenge.letters.length * 15;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF14161D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.accent.withValues(alpha: 0.45)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: p.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '"${challenge.word}" Tamamlandı!',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ort. Doğruluk: %$avgAccuracy · +$bonusXp XP',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6EE7B7),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (int i = 0; i < challenge.letters.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF6EE7B7).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            challenge.letters[i],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '%${i < scores.length ? scores[i] : avgAccuracy}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6EE7B7),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        AppState.instance.exitWordPractice();
                        setState(() {
                          _latestPrediction = null;
                          _wordStepBanner = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Bitir'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        AppState.instance.startNextWordChallenge();
                        setState(() {
                          _latestPrediction = null;
                          _predictionError = null;
                          _wordStepBanner = null;
                        });
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text(
                        'Sonraki Kelime',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _stepLetter(int delta) {
    final state = AppState.instance;
    const list = LetterInfo.alphabets;
    final idx = list.indexOf(state.activeLetter);
    final nextIdx = (idx + delta) % list.length;
    final nextLetter = list[nextIdx < 0 ? list.length - 1 : nextIdx];
    _selectLetter(nextLetter);
  }

  void _showLetterPickerSheet(BuildContext context, AppPalette p) {
    final state = AppState.instance;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: const Color(0xFF14161D),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Hedef Harf Seç',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${state.learnedCount} / ${state.totalLetters} Öğrenildi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: LetterInfo.alphabets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (_, idx) {
                  final ch = LetterInfo.alphabets[idx];
                  final selected = ch == state.activeLetter;
                  final learned = state.isLearned(ch);
                  final guide = state.getGuide(ch);

                  return InkWell(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _selectLetter(ch);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: selected ? p.primaryGradient : null,
                        color: selected
                            ? null
                            : Colors.white.withValues(
                                alpha: learned ? 0.12 : 0.06,
                              ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.45)
                              : learned
                                  ? const Color(0xFF6EE7B7)
                                      .withValues(alpha: 0.55)
                                  : Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                ch,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                guide.handCount == 1 ? '1 El' : '2 El',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ),
                          if (learned)
                            const Positioned(
                              right: 5,
                              top: 5,
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 11,
                                color: Color(0xFF6EE7B7),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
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
      listenable: Listenable.merge([AppState.instance, _onnx, _landmarkOnnx]),
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;
        final target = state.activeLetter;
        final info = state.getGuide(target);
        final controller = _controller;
        final isPreviewReady =
            controller != null && controller.value.isInitialized;
        final prediction = _latestPrediction;
        final hasPrediction = prediction != null;
        final isMatched = hasPrediction &&
            prediction.meetsThreshold &&
            prediction.letter == target;
        final isWrong = hasPrediction && !isMatched;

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
                    child: (kIsWeb &&
                            controller.description.lensDirection ==
                                CameraLensDirection.front)
                        ? Transform.flip(
                            flipX: true,
                            child: CameraPreview(controller),
                          )
                        : CameraPreview(controller),
                  ),
                ),

              // Canlı Modda 21 Eklem El İskeleti Çizimi
              if (isPreviewReady &&
                  _captureMode == _PracticeCaptureMode.live &&
                  _liveLandmarks.hasHands)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: HandSkeletonPainter(
                        result: _liveLandmarks,
                        primaryColor: p.accent,
                        secondaryColor: p.accentSecondary,
                      ),
                    ),
                  ),
                ),

              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Üst Bar (odak maskesi ile kesintisiz %55 koyu zemin)
                    Container(
                      color: Colors.black.withValues(alpha: 0.55),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: () => _showLetterPickerSheet(context, p),
                                borderRadius: BorderRadius.circular(99),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.22),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          children: [
                                            TextSpan(
                                              text: 'Hedef: ',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.white
                                                    .withValues(alpha: 0.88),
                                              ),
                                            ),
                                            TextSpan(
                                              text: target,
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 20,
                                        color: Colors.white
                                            .withValues(alpha: 0.85),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  _circleAction(
                                    icon: _showMiniGuide
                                        ? Icons.visibility_rounded
                                        : Icons.help_outline,
                                    active: _showMiniGuide,
                                    activeColor: p.accent,
                                    onTap: () => setState(
                                      () => _showMiniGuide = !_showMiniGuide,
                                    ),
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
                          if (state.isWordPracticeActive) ...[
                            const SizedBox(height: 8),
                            _buildWordProgressStrip(state, p),
                          ],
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
                            const labelReserve = 36.0;
                            final usableHeight = math.max(
                              120.0,
                              constraints.maxHeight - labelReserve,
                            );
                            final boxSize = math.min(
                                  constraints.maxWidth,
                                  usableHeight,
                                ) *
                                _cropFraction;
                            final left = (constraints.maxWidth - boxSize) / 2;
                            final top = (usableHeight - boxSize) / 2;
                            final cutoutRect = Rect.fromLTWH(
                              left,
                              top,
                              boxSize,
                              boxSize,
                            );

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                // Kare dışında %55 koyu odak maskesi (canlı modda el iskeleti için kapalı)
                                if (_captureMode == _PracticeCaptureMode.photo)
                                  CustomPaint(
                                    painter: _ViewfinderScrimPainter(
                                      cutoutRect: cutoutRect,
                                      cornerRadius: 24,
                                      scrimColor:
                                          Colors.black.withValues(alpha: 0.55),
                                    ),
                                  ),
                                Positioned(
                                  left: left,
                                  top: top,
                                  width: boxSize,
                                  height: boxSize,
                                  child: CustomPaint(
                                    painter: _ViewfinderCornerPainter(
                                      color: isMatched
                                          ? const Color(0xFF6EE7B7)
                                          : isWrong
                                              ? Colors.redAccent.shade100
                                              : Colors.white
                                                  .withValues(alpha: 0.9),
                                      strokeWidth:
                                          (isMatched || isWrong) ? 4 : 3,
                                    ),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        color: isMatched
                                            ? const Color(0xFF6EE7B7)
                                                .withValues(alpha: 0.12)
                                            : isWrong
                                                ? Colors.redAccent
                                                    .withValues(alpha: 0.12)
                                                : Colors.transparent,
                                      ),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.all(16),
                                      child: _buildFrameOverlay(
                                        isPreviewReady,
                                        isMatched,
                                        isWrong,
                                        target,
                                        p.accent,
                                      ),
                                    ),
                                  ),
                                ),
                                if (isPreviewReady && _cameraError == null)
                                  Positioned(
                                    left: 20,
                                    right: 20,
                                    top: top + boxSize + 10,
                                    child: Text(
                                      _captureMode == _PracticeCaptureMode.live
                                          ? (!_liveLandmarks.hasHands
                                              ? 'Elinizi kameraya gösterin'
                                              : isMatched
                                                  ? 'Harika! $target harfini sabit tutun'
                                                  : '21 eklem takip ediliyor · Hedef: $target')
                                          : isMatched
                                              ? 'Harika! $target harfi doğru'
                                              : isWrong
                                                  ? 'Yanlış, elinizi kareye yerleştirip tekrar deneyin'
                                                  : 'Elinizi aydınlık karenin içine yerleştirip fotoğraf çekin',
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: (isMatched || isWrong)
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: isMatched
                                            ? const Color(0xFF6EE7B7)
                                            : isWrong
                                                ? Colors.redAccent.shade100
                                                : Colors.white
                                                    .withValues(alpha: 0.88),
                                      ),
                                    ),
                                  ),
                                // Sağ üstte açılıp kapanabilen mini referans kartı (PiP)
                                Positioned(
                                  right: 12,
                                  top: 8,
                                  child: AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    child: _showMiniGuide
                                        ? _buildMiniReferenceCard(
                                            context,
                                            p,
                                            info,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),

                    // Alt kontroller + değerlendirme kartı (odak maskesi ile uyumlu %55 zemin)
                    Container(
                      color: Colors.black.withValues(alpha: 0.55),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Mod Seçici (Fotoğraf / MediaPipe Canlı Mod) + Çekim Kontrolleri
                          if (isPreviewReady && _cameraError == null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _modeChip(
                                        mode: _PracticeCaptureMode.photo,
                                        icon: Icons.camera_alt_outlined,
                                        label: 'Fotoğraf',
                                        p: p,
                                      ),
                                      const SizedBox(width: 8),
                                      _modeChip(
                                        mode: _PracticeCaptureMode.live,
                                        icon: Icons.sensors_rounded,
                                        label: 'Canlı (MediaPipe)',
                                        p: p,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (_captureMode ==
                                      _PracticeCaptureMode.photo) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _delayChip(0, 'Anlık', p),
                                        const SizedBox(width: 8),
                                        _delayChip(3, '3 sn', p),
                                        const SizedBox(width: 8),
                                        _delayChip(5, '5 sn', p),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: SizedBox(
                                            height: 48,
                                            child: FilledButton.icon(
                                              onPressed: _isPredicting
                                                  ? null
                                                  : _onCapturePressed,
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    _countdownRemaining != null
                                                        ? Colors
                                                            .redAccent.shade200
                                                        : p.accent,
                                                foregroundColor: Colors.white,
                                                disabledBackgroundColor: p
                                                    .accent
                                                    .withValues(alpha: 0.5),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                              ),
                                              icon: _isPredicting
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                    )
                                                  : Icon(
                                                      _countdownRemaining !=
                                                              null
                                                          ? Icons.close
                                                          : (_selectedDelaySeconds >
                                                                  0
                                                              ? Icons
                                                                  .timer_outlined
                                                              : Icons
                                                                  .camera_alt_outlined),
                                                      size: 20,
                                                    ),
                                              label: Text(
                                                _isPredicting
                                                    ? 'Analiz ediliyor...'
                                                    : _countdownRemaining !=
                                                            null
                                                        ? 'İptal Et ($_countdownRemaining sn)'
                                                        : _selectedDelaySeconds >
                                                                0
                                                            ? '$_selectedDelaySeconds sn Sonra Çek'
                                                            : 'Fotoğraf Çek',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (isMatched) ...[
                                          const SizedBox(width: 8),
                                          SizedBox(
                                            height: 48,
                                            child: FilledButton.icon(
                                              onPressed: () {
                                                HapticFeedback
                                                    .selectionClick();
                                                _stepLetter(1);
                                              },
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    const Color(0xFF10B981),
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 18,
                                              ),
                                              label: const Text(
                                                'Sonraki',
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ] else
                                    Builder(
                                      builder: (_) {
                                        final isSupported =
                                            HandLandmarkerService
                                                .instance.isSupportedPlatform;
                                        final hasHands =
                                            _liveLandmarks.hasHands;
                                        final statusColor = hasHands
                                            ? const Color(0xFF6EE7B7)
                                            : p.accent;

                                        return Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: statusColor
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color: statusColor
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              _LiveHoldRingBadge(
                                                color: statusColor,
                                                progress: _holdProgress > 0
                                                    ? _holdProgress
                                                    : (hasHands ? 1.0 : 0.25),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  !isSupported
                                                      ? 'Canlı iskelet takibi iPhone (iOS) üzerinde aktiftir. Bu cihazda Fotoğraf modunu kullanın.'
                                                      : hasHands
                                                          ? '21 eklem MLP aktif · Hedefi 1.2 sn sabit tutun'
                                                          : 'Elinizi kameraya gösterin. El algılanınca iskelet ve tahmin başlar.',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    height: 1.3,
                                                    color: Colors.white
                                                        .withValues(alpha: 0.9),
                                                  ),
                                                ),
                                              ),
                                              if (isSupported) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: hasHands
                                                        ? const Color(
                                                                0xFF10B981)
                                                            .withValues(
                                                                alpha: 0.28)
                                                        : Colors.white
                                                            .withValues(
                                                                alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            99),
                                                  ),
                                                  child: Text(
                                                    hasHands
                                                        ? '${_liveLandmarks.handCount} El'
                                                        : '0 El',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: hasHands
                                                          ? const Color(
                                                              0xFF6EE7B7)
                                                          : Colors.white
                                                              .withValues(
                                                                  alpha: 0.8),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),

                          // Alt Algılama Özet Kartı (Yüzen alt menünün üzerinde temiz boşluk)
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.48),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'DEĞERLENDİRME ($target HARFİ)',
                                            style: TextStyle(
                                              fontSize: 10,
                                              letterSpacing: 0.6,
                                              color: Colors.white
                                                  .withValues(alpha: 0.68),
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
                                if (isPreviewReady &&
                                    !_isPredicting &&
                                    prediction != null &&
                                    prediction.topPredictions.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  _buildTopPredictionsBar(
                                    prediction.topPredictions,
                                    target: target,
                                    accent: p.accent,
                                  ),
                                ],
                              ],
                            ),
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

    if (_isPredicting) {
      return Text(
        'Fotoğraf analiz ediliyor...',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      );
    }

    if (_predictionError != null) {
      return Text(
        _predictionError!,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.redAccent.shade100,
        ),
      );
    }

    final isLiveMode = _captureMode == _PracticeCaptureMode.live;
    if (isLiveMode && _landmarkOnnx.errorMessage != null) {
      return Text(
        'Landmark model yükleme hatası',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.redAccent.shade100,
        ),
      );
    }

    if (isLiveMode && !_landmarkOnnx.isLoaded) {
      return Text(
        'Landmark modeli yükleniyor...',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      );
    }

    if (!isLiveMode && _onnx.errorMessage != null) {
      return Text(
        'Model yükleme hatası',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.redAccent.shade100,
        ),
      );
    }

    if (!isLiveMode && !_onnx.isLoaded) {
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
        _captureMode == _PracticeCaptureMode.live
            ? (_liveLandmarks.hasHands
                ? 'El algılandı, analiz ediliyor...'
                : 'Elinizi kameraya gösterin')
            : 'Değerlendirme için fotoğraf çekin',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      );
    }

    final color =
        isMatched ? const Color(0xFF6EE7B7) : Colors.redAccent.shade100;

    return Row(
      children: [
        Text(
          isMatched ? 'Doğru' : 'Yanlış',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Algılanan: ${prediction.letter} (%${prediction.confidencePercent})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopPredictionsBar(
    List<LabelScore> topPredictions, {
    required String target,
    required Color accent,
  }) {
    return Row(
      children: [
        for (int i = 0; i < topPredictions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (_) {
                final item = topPredictions[i];
                final isTarget = item.letter == target;
                final barColor = isTarget
                    ? const Color(0xFF6EE7B7)
                    : (i == 0 ? accent : Colors.white.withValues(alpha: 0.45));

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: isTarget ? 0.14 : 0.07,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isTarget
                          ? const Color(0xFF6EE7B7).withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#${i + 1} ${item.letter}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isTarget
                                  ? const Color(0xFF6EE7B7)
                                  : Colors.white,
                            ),
                          ),
                          Text(
                            '%${item.confidencePercent}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: item.confidence.clamp(0.0, 1.0),
                          minHeight: 4,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFrameOverlay(
    bool isPreviewReady,
    bool isMatched,
    bool isWrong,
    String target,
    Color accent,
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
    if (isPreviewReady && _countdownRemaining != null) {
      return Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.58),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          '$_countdownRemaining',
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      );
    }
    if (isPreviewReady &&
        _captureMode == _PracticeCaptureMode.live &&
        (_holdProgress > 0 || _liveHoldConfirmed)) {
      return LiveHoldProgressRing(
        progress: _liveHoldConfirmed ? 1.0 : _holdProgress,
        targetLetter: target,
        accent: accent,
        confirmed: _liveHoldConfirmed,
      );
    }
    if (isPreviewReady && (isMatched || isWrong)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.50),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          isMatched ? 'Doğru ✓' : 'Yanlış ✕',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color:
                isMatched ? const Color(0xFF6EE7B7) : Colors.redAccent.shade100,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _modeChip({
    required _PracticeCaptureMode mode,
    required IconData icon,
    required String label,
    required AppPalette p,
  }) {
    final selected = _captureMode == mode;
    return InkWell(
      onTap: () async {
        if (_captureMode == mode) return;
        HapticFeedback.selectionClick();
        _cancelCountdown(notify: false);
        setState(() {
          _captureMode = mode;
          _latestPrediction = null;
          _predictionError = null;
        });
        if (mode == _PracticeCaptureMode.live) {
          await _startLiveStream();
        } else {
          await _stopLiveStream();
        }
      },
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected ? p.primaryGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: Colors.white.withValues(alpha: selected ? 1.0 : 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _delayChip(int seconds, String label, AppPalette p) {
    final selected = _selectedDelaySeconds == seconds;
    return InkWell(
      onTap: (_countdownRemaining != null || _isPredicting)
          ? null
          : () => setState(() => _selectedDelaySeconds = seconds),
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? p.accent
              : Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? p.accent
                : Colors.white.withValues(alpha: 0.35),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: selected ? 1.0 : 0.85),
          ),
        ),
      ),
    );
  }

  Widget _buildWordProgressStrip(AppState state, AppPalette p) {
    final challenge = state.activeWordChallenge!;
    final letters = challenge.letters;
    final currentIdx = state.wordLetterIndex;

    return Container(
      key: const ValueKey('word_progress_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'KELİME',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (int i = 0; i < letters.length; i++)
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: i == currentIdx ? p.primaryGradient : null,
                          color: i < currentIdx
                              ? const Color(0xFF10B981)
                              : (i > currentIdx
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : null),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: i == currentIdx
                                ? Colors.white.withValues(alpha: 0.6)
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          letters[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: i <= currentIdx
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  state.exitWordPractice();
                  setState(() {
                    _latestPrediction = null;
                    _wordStepBanner = null;
                  });
                },
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
          if (_wordStepBanner != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _wordStepBanner!,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6EE7B7),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniReferenceCard(
    BuildContext context,
    AppPalette p,
    LetterInfo info,
  ) {
    return GestureDetector(
      key: ValueKey('pip_${info.letter}'),
      onTap: () => _showReferenceModal(context, p, info),
      child: Container(
        width: 146,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF14161D).withValues(alpha: 0.84),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: p.accent.withValues(alpha: 0.55),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: p.primaryGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    info.letter,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    info.handCount == 1 ? 'Tek El' : 'Çift El',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _showMiniGuide = false),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (info.assetPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  info.assetPath!,
                  height: 54,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            if (info.assetPath != null) const SizedBox(height: 6),
            Text(
              info.tip,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.32,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Büyütmek için dokun',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: p.accentSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
    Color? activeColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active
              ? (activeColor ?? Colors.white).withValues(alpha: 0.85)
              : Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
          border: active
              ? Border.all(color: Colors.white.withValues(alpha: 0.4))
              : null,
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

/// 2. referans görseldeki 4 köşeli L-şekilli AR/AI vizör köşeleri
class _ViewfinderCornerPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _ViewfinderCornerPainter({
    required this.color,
    this.strokeWidth = 3,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const r = 24.0;
    const len = 32.0;
    final w = size.width;
    final h = size.height;

    // Sol üst
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Sağ üst
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, len),
      paint,
    );
    // Sağ alt
    canvas.drawPath(
      Path()
        ..moveTo(w, h - len)
        ..lineTo(w, h - r)
        ..quadraticBezierTo(w, h, w - r, h)
        ..lineTo(w - len, h),
      paint,
    );
    // Sol alt
    canvas.drawPath(
      Path()
        ..moveTo(len, h)
        ..lineTo(r, h)
        ..quadraticBezierTo(0, h, 0, h - r)
        ..lineTo(0, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ViewfinderCornerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// Merkezdeki el kırpma karesini açık bırakıp çevresini koyulaştıran odak maskesi
class _ViewfinderScrimPainter extends CustomPainter {
  final Rect cutoutRect;
  final double cornerRadius;
  final Color scrimColor;

  const _ViewfinderScrimPainter({
    required this.cutoutRect,
    this.cornerRadius = 24,
    required this.scrimColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final holePath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          cutoutRect,
          Radius.circular(cornerRadius),
        ),
      );

    final scrimPath = Path.combine(PathOperation.difference, fullPath, holePath);
    final paint = Paint()
      ..color = scrimColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(scrimPath, paint);
  }

  @override
  bool shouldRepaint(covariant _ViewfinderScrimPainter oldDelegate) =>
      oldDelegate.cutoutRect != cutoutRect ||
      oldDelegate.cornerRadius != cornerRadius ||
      oldDelegate.scrimColor != scrimColor;
}

/// MediaPipe canlı modda sabit tutma (hold-to-confirm) halkası için durum göstergesi
class _LiveHoldRingBadge extends StatelessWidget {
  final Color color;
  final double progress;

  const _LiveHoldRingBadge({
    required this.color,
    this.progress = 0.72,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            strokeWidth: 2.5,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          const Icon(
            Icons.pan_tool_alt_outlined,
            size: 14,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
