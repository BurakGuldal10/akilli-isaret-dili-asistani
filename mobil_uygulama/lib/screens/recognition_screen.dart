import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';
import '../widgets/camera_permission_dialog.dart';

/// Canlı Pratik (Kamera) Ekranı: Gerçek kamera önizlemesi, izin akışı ve (?) referans penceresi
class RecognitionScreen extends StatefulWidget {
  final bool isActive;

  const RecognitionScreen({super.key, this.isActive = true});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitializing = false;
  bool _permissionPermanentlyDenied = false;
  String? _cameraError;
  bool _lastFrontPref = AppState.instance.useFrontCamera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppState.instance.addListener(_onAppStateChanged);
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
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      await controller.dispose();
    }
  }

  Future<void> _initCameraFlow() async {
    if (!mounted) return;
    final state = AppState.instance;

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
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _cameraError = 'Kamera başlatılamadı.';
        });
      }
    }
  }

  void _stepLetter(int delta) {
    final state = AppState.instance;
    const list = LetterInfo.alphabets;
    final idx = list.indexOf(state.activeLetter);
    final nextIdx = (idx + delta) % list.length;
    state.setActiveLetter(list[nextIdx < 0 ? list.length - 1 : nextIdx]);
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
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;
        final target = state.activeLetter;
        final info = state.getGuide(target);
        final controller = _controller;
        final isPreviewReady =
            controller != null && controller.value.isInitialized;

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

                    // Genişletilmiş El Kadrajı Alanı (Sağa/sola kaydırarak harf geçişi)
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
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          child: Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: _buildFrameOverlay(isPreviewReady, p),
                          ),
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
                                'ALGILANAN',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 0.6,
                                  color: Colors.white.withValues(alpha: 0.68),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    target,
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF6EE7B7),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isPreviewReady
                                        ? 'Model bekleniyor'
                                        : 'Kamera hazır değil',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF6EE7B7),
                                    ),
                                  ),
                                ],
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

  Widget _buildFrameOverlay(bool isPreviewReady, AppPalette p) {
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
    if (isPreviewReady) {
      return Text(
        'Elinizi bu alanın içinde tutun',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withValues(alpha: 0.72),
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
