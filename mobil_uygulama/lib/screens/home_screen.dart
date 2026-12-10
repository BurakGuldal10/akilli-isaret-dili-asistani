import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../providers/app_state.dart';
import 'completed_letters_screen.dart';
import 'letter_cards_screen.dart';

/// Ana Sayfa: 3. referans görseldeki canlı pastel bloklar + koyu alt panel oyunsu düzeni
class HomeScreen extends StatelessWidget {
  final VoidCallback onOpenPractice;
  final VoidCallback onOpenSettings;

  const HomeScreen({
    super.key,
    required this.onOpenPractice,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;
        final nextLetter = state.nextUnlearnedLetter;
        final nextInfo = state.getGuide(nextLetter);

        return SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ÜST BÖLÜM: FERAH ZEMİN + CANLI PASTEL BLOKLAR
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(state, p),
                    const SizedBox(height: 16),

                    // Oyunsu Hedef Şeridi (Lavanta)
                    InkWell(
                      onTap: () {
                        state.setActiveLetter(nextLetter);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LetterCardsScreen(
                              initialLetter: nextLetter,
                              onPracticeLetter: (letter) {
                                state.setActiveLetter(letter);
                                onOpenPractice();
                              },
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDFD5FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF14161D),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                nextLetter,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Günün Hedefi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF14161D),
                                    ),
                                  ),
                                  Text(
                                    '$nextLetter Harfini öğren (${nextInfo.handCount == 1 ? 'Tek el' : 'Çift el'})',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF3E3A54),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: Color(0xFF14161D),
                              size: 24,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // İstatistik Başlığı
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'İlerleme',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: p.text,
                          ),
                        ),
                        Text(
                          '23 Harf · TİD',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 3. Görseldeki Yan Yana Canlı Pastel Bloklar (Filigranlı Oyun Kartları)
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: const Color(0xFFC4F5B8),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -10,
                                  bottom: -10,
                                  child: Icon(
                                    Icons.emoji_events_rounded,
                                    size: 64,
                                    color: const Color(0xFF1C3B1A)
                                        .withValues(alpha: 0.12),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Başarı',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1C3B1A),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '%${state.progressPercent}',
                                        style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -1,
                                          color: Color(0xFF14161D),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD8A8),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -10,
                                  bottom: -10,
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: 68,
                                    color: const Color(0xFF4A2C0A)
                                        .withValues(alpha: 0.12),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Öğrenilen',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF4A2C0A),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${state.learnedCount} / ${state.totalLetters}',
                                        style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -1,
                                          color: Color(0xFF14161D),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ALT BÖLÜM: 3. GÖRSELDEKİ İKONİK KOYU PANEL (#14161D)
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                  decoration: const BoxDecoration(
                    color: Color(0xFF14161D),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _darkPanelRow(
                        color: const Color(0xFF3B82F6),
                        icon: Icons.style_rounded,
                        title: 'Harf Kartları',
                        subtitle: 'Görerek öğren ve işaretle',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LetterCardsScreen(
                                onPracticeLetter: (letter) {
                                  state.setActiveLetter(letter);
                                  onOpenPractice();
                                },
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      _darkPanelRow(
                        color: const Color(0xFFEC4899),
                        icon: Icons.emoji_events_rounded,
                        title: 'Tamamlananlar',
                        subtitle: 'Ort. doğruluk: %${state.averageAccuracy}',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CompletedLettersScreen(
                                onReviewLetter: (letter) {
                                  state.setActiveLetter(letter);
                                  onOpenPractice();
                                },
                              ),
                            ),
                          );
                        },
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onOpenPractice,
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: const Text(
                            'Kamerayla AI Pratik Başlat',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: const Color(0xFF232734),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(AppState state, AppPalette p) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Merhaba, ${state.userName}',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            color: p.text,
          ),
        ),
        Row(
          children: [
            // Oyunsu XP / Seri Rozeti
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0D4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: Color(0xFFFF6B00),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${state.learnedCount * 10} XP',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF14161D),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onOpenSettings,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 19,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _darkPanelRow({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
