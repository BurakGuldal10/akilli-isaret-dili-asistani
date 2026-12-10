import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';
import '../services/onnx_inference_service.dart';
import '../widgets/delete_account_sheet.dart';
import 'login_screen.dart';

/// Ayarlar Ekranı: Gece/Gündüz modu, 5 vurgu rengi, kamera seçimi, çıkış & hesap silme
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final onnx = OnnxInferenceService.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.instance, onnx]),
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ayarlar',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 18),
                _sectionLabel('GÖRÜNÜM', p),
                const SizedBox(height: 8),
                _groupedCard(
                  p: p,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: p.accentSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.dark_mode_outlined,
                                  size: 18,
                                  color: p.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Gece Modu',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: p.text,
                                    ),
                                  ),
                                  Text(
                                    state.isDarkMode
                                        ? 'Koyu tema aktif'
                                        : 'Açık tema aktif',
                                    style: TextStyle(fontSize: 11, color: p.muted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Switch.adaptive(
                            value: state.isDarkMode,
                            activeTrackColor: p.accent,
                            onChanged: state.toggleDarkMode,
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Vurgu Rengi',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              Text(
                                state.accent.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: AppAccent.values.map((accent) {
                              final selected = accent == state.accent;
                              final color =
                                  state.isDarkMode ? accent.dark : accent.light;
                              return Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: InkWell(
                                  onTap: () => state.setAccent(accent),
                                  borderRadius: BorderRadius.circular(99),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: selected
                                          ? Border.all(color: p.text, width: 2.5)
                                          : null,
                                    ),
                                    child: selected
                                        ? Icon(
                                            Icons.check,
                                            size: 16,
                                            color: state.isDarkMode
                                                ? const Color(0xFF0F172A)
                                                : Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sectionLabel('UYGULAMA', p),
                const SizedBox(height: 8),
                _groupedCard(
                  p: p,
                  children: [
                    InkWell(
                      onTap: () => state.setUseFrontCamera(!state.useFrontCamera),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kamera Seçimi',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  state.useFrontCamera
                                      ? 'Ön Kamera'
                                      : 'Arka Kamera',
                                  style: TextStyle(fontSize: 11, color: p.muted),
                                ),
                              ],
                            ),
                            Icon(Icons.chevron_right, size: 18, color: p.muted),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              onnx.errorMessage != null
                                  ? Icons.error_outline
                                  : Icons.memory_rounded,
                              size: 18,
                              color: onnx.errorMessage != null
                                  ? p.danger
                                  : p.accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Çevrimdışı ONNX Model Durumu',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  onnx.errorMessage != null
                                      ? onnx.errorMessage!
                                      : onnx.isLoading
                                          ? 'Model cihazda yükleniyor...'
                                          : onnx.isLoaded
                                              ? 'Hazır · MobileNetV2 (${onnx.classCount} Harf, Sunucusuz)'
                                              : 'Cihaz içi hazır · ${LetterInfo.alphabets.length} Harf (Çevrimdışı)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: onnx.errorMessage != null
                                        ? p.danger
                                        : p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: onnx.errorMessage != null
                                  ? p.dangerSoft
                                  : p.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              onnx.errorMessage != null
                                  ? 'Hata'
                                  : onnx.isLoaded
                                      ? 'Aktif'
                                      : 'Çevrimdışı',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: onnx.errorMessage != null
                                    ? p.danger
                                    : p.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Güven Eşiği',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              Text(
                                '%${(state.confidenceThreshold * 100).round()}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tahminin kabul edilmesi için gereken minimum model güveni',
                            style: TextStyle(fontSize: 11, color: p.muted),
                          ),
                          Slider(
                            value: state.confidenceThreshold,
                            min: 0.30,
                            max: 0.90,
                            divisions: 12,
                            activeColor: p.accent,
                            onChanged: state.setConfidenceThreshold,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sectionLabel('HESAP', p),
                const SizedBox(height: 8),
                _groupedCard(
                  p: p,
                  children: [
                    InkWell(
                      onTap: () {
                        state.signOut();
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (_) => false,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: p.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.logout, size: 17, color: p.text),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Çıkış Yap',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: p.text,
                                    ),
                                  ),
                                  if (state.userEmail.isNotEmpty)
                                    Text(
                                      state.userEmail,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.muted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, size: 18, color: p.muted),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    InkWell(
                      onTap: () async {
                        final confirmed = await DeleteAccountSheet.show(context, p);
                        if (confirmed == true && context.mounted) {
                          state.deleteAccount();
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (_) => false,
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: p.dangerSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.close, size: 17, color: p.danger),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hesabı Sil',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: p.danger,
                                    ),
                                  ),
                                  Text(
                                    'Tüm veriler kalıcı olarak silinir',
                                    style: TextStyle(fontSize: 11, color: p.muted),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, size: 18, color: p.danger),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: p.muted,
        ),
      ),
    );
  }

  Widget _groupedCard({
    required AppPalette p,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
