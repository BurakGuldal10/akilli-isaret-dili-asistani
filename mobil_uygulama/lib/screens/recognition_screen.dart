import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';
import '../widgets/camera_permission_dialog.dart';

/// Canlı Pratik (Kamera) Ekranı (1. Seçenek): Genişletilmiş kadraj ve (?) ipucu penceresi
class RecognitionScreen extends StatefulWidget {
  const RecognitionScreen({super.key});

  @override
  State<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends State<RecognitionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensurePermission();
    });
  }

  Future<void> _ensurePermission() async {
    final state = AppState.instance;
    if (state.hasCameraPermission || !mounted) return;
    final granted = await CameraPermissionDialog.show(context, state.palette);
    if (granted == true) {
      state.grantCameraPermission();
    }
  }

  void _stepLetter(int delta) {
    final state = AppState.instance;
    const list = LetterInfo.alphabets;
    final idx = list.indexOf(state.activeLetter);
    final nextIdx = (idx + delta) % list.length;
    state.setActiveLetter(list[nextIdx < 0 ? list.length - 1 : nextIdx]);
  }

  void _showReferenceModal(BuildContext context, AppPalette p, LetterInfo info) {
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
    final state = AppState.instance;
    final p = state.palette;
    final target = state.activeLetter;
    final info = state.getGuide(target);

    return Container(
      color: p.cameraBg,
      child: SafeArea(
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
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Hedef: ',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.78),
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
                        onTap: () => _showReferenceModal(context, p, info),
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

            // Genişletilmiş El Kadrajı Alanı
            Expanded(
              child: Center(
                child: Container(
                  width: 250,
                  height: 295,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.36),
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    state.hasCameraPermission
                        ? 'Elinizi bu alanın içinde tutun'
                        : 'Kamera önizlemesi için izin bekleniyor',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ),
            ),

            // Alt Algılama Özet Kartı
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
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
                          color: Colors.white.withValues(alpha: 0.62),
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
                          const Text(
                            'Model bekleniyor',
                            style: TextStyle(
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
                      _stepButton(Icons.chevron_left, () => _stepLetter(-1)),
                      const SizedBox(width: 8),
                      _stepButton(Icons.chevron_right, () => _stepLetter(1)),
                    ],
                  ),
                ],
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
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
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
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: Colors.white),
      ),
    );
  }
}
