import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';
import 'completed_letters_screen.dart';
import 'letter_cards_screen.dart';

/// Ana Sayfa: Seçili AppPalette ve açık/koyu tema ile uyumlu modern öğrenme paneli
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(state, p),
                const SizedBox(height: 16),

                // Günün Hedefi Kartı (Seçili vurgu paletine uyumlu)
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
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: p.accent.withValues(alpha: p.isDark ? 0.35 : 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: p.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            nextLetter,
                            style: const TextStyle(
                              fontSize: 19,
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
                              Text(
                                'Günün Hedefi',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$nextLetter harfini öğren (${nextInfo.handCount == 1 ? 'Tek el' : 'Çift el'})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: p.accent.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: p.accent,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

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
                      '${state.totalLetters} Harf · TİD',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Tema Uyumlu İstatistik Kartları
                Row(
                  children: [
                    Expanded(
                      child: _statBlock(
                        bgColor: p.successSoft,
                        borderColor: p.success.withValues(
                          alpha: p.isDark ? 0.35 : 0.25,
                        ),
                        labelColor: p.success,
                        valueColor: p.text,
                        watermarkColor: p.success.withValues(alpha: 0.15),
                        watermarkIcon: Icons.emoji_events_rounded,
                        label: 'Başarı',
                        value: '%${state.progressPercent}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _statBlock(
                        bgColor: p.accentSecondarySoft,
                        borderColor: p.accentSecondary.withValues(
                          alpha: p.isDark ? 0.35 : 0.25,
                        ),
                        labelColor: p.accentSecondary,
                        valueColor: p.text,
                        watermarkColor:
                            p.accentSecondary.withValues(alpha: 0.16),
                        watermarkIcon: Icons.star_rounded,
                        label: 'Öğrenilen',
                        value: '${state.learnedCount} / ${state.totalLetters}',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Kompakt 23 Harflik İlerleme Izgarası
                _buildAlphabetGrid(state, p),

                const SizedBox(height: 18),

                // Tema Uyumlu Eylem Paneli
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.panelBg,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: p.panelBorder),
                    boxShadow: p.cardShadow,
                  ),
                  child: Column(
                    children: [
                      _panelActionRow(
                        p: p,
                        color: p.accent,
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
                      Divider(height: 24, color: p.border),
                      _panelActionRow(
                        p: p,
                        color: p.accentSecondary,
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
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: p.primaryGradient,
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: [
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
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
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlphabetGrid(AppState state, AppPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.panelBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.panelBorder),
        boxShadow: p.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Alfabe İlerlemesi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: p.text,
                ),
              ),
              Row(
                children: [
                  _legendDot(color: p.success, label: 'Öğrenildi', muted: p.muted),
                  const SizedBox(width: 10),
                  _legendDot(color: p.accent, label: 'Aktif', muted: p.muted),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Kamerada pratik yapmak için bir harfe dokun',
            style: TextStyle(
              fontSize: 11.5,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: LetterInfo.alphabets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (_, idx) {
              final ch = LetterInfo.alphabets[idx];
              final isActive = ch == state.activeLetter;
              final isLearned = state.isLearned(ch);

              return InkWell(
                key: ValueKey('home_letter_$ch'),
                onTap: () {
                  state.setActiveLetter(ch);
                  onOpenPractice();
                },
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: isActive ? p.primaryGradient : null,
                    color: isActive
                        ? null
                        : (isLearned ? p.successSoft : p.surfaceAlt),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: isActive
                          ? p.accent
                          : isLearned
                              ? p.success.withValues(alpha: p.isDark ? 0.55 : 0.45)
                              : p.border,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        ch,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              (isActive || isLearned) ? FontWeight.w800 : FontWeight.w600,
                          color: isActive
                              ? Colors.white
                              : (isLearned ? p.success : p.muted),
                        ),
                      ),
                      if (isLearned && !isActive)
                        Positioned(
                          right: 3,
                          top: 3,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: p.success,
                              shape: BoxShape.circle,
                            ),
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
    );
  }

  Widget _legendDot({
    required Color color,
    required String label,
    required Color muted,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
      ],
    );
  }

  Widget _statBlock({
    required Color bgColor,
    required Color borderColor,
    required Color labelColor,
    required Color valueColor,
    required Color watermarkColor,
    required IconData watermarkIcon,
    required String label,
    required String value,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -10,
            child: Icon(
              watermarkIcon,
              size: 64,
              color: watermarkColor,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: labelColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(AppState state, AppPalette p) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Merhaba, ${state.userName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              color: p.text,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          children: [
            // Tema Uyumlu XP / Seri Rozeti
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.warningSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: p.warning.withValues(alpha: p.isDark ? 0.35 : 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: p.warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${state.learnedCount * 10} XP',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: p.text,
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
                  gradient: p.primaryGradient,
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

  Widget _panelActionRow({
    required AppPalette p,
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
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: p.isDark ? 0.22 : 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.muted,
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
              color: p.surfaceAlt,
              border: Border.all(color: p.border),
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: p.text,
            ),
          ),
        ],
      ),
    );
  }
}
