import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../providers/app_state.dart';
import 'completed_letters_screen.dart';
import 'letter_cards_screen.dart';

/// Ana Sayfa (Home): Modern ambient derinlik, dairesel ilerleme kartı ve sade eylemler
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

        return Stack(
          children: [
            // Üstte hafif ambient ışıltı
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.65, -0.75),
                    radius: 0.95,
                    colors: [p.glow, Colors.transparent],
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(state, p),
                    const SizedBox(height: 22),
                    _buildProgressCard(context, state, p),
                    const SizedBox(height: 16),
                    _buildHeroActionCard(
                      p: p,
                      eyebrow: 'Adım Adım',
                      title: 'Harf Kartları',
                      subtitle: '23 harflik TİD rehberini keşfet',
                      icon: Icons.style_outlined,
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
                    const SizedBox(height: 12),
                    _buildSecondaryCard(
                      p: p,
                      eyebrow: 'Canlı Tanıma',
                      title: 'Kamerayla Pratik',
                      subtitle: 'İşaretlerini gerçek zamanlı test et',
                      icon: Icons.camera_alt_outlined,
                      onTap: onOpenPractice,
                    ),
                    const SizedBox(height: 16),
                    _buildContinueCard(
                      p: p,
                      letter: nextLetter,
                      handLabel: nextInfo.handCount == 1 ? 'Tek el' : 'Çift el',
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
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(AppState state, AppPalette p) {
    final initials = state.userName.isNotEmpty
        ? state.userName.substring(0, 1).toUpperCase()
        : 'K';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accentSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.accent.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hoş geldin,',
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
                Text(
                  state.userName,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: p.text,
                  ),
                ),
              ],
            ),
          ],
        ),
        InkWell(
          onTap: onOpenSettings,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
              boxShadow: p.cardShadow,
            ),
            child: Icon(Icons.tune_rounded, size: 20, color: p.text),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard(
    BuildContext context,
    AppState state,
    AppPalette p,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border),
        boxShadow: p.cardShadow,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 68,
                  height: 68,
                  child: CircularProgressIndicator(
                    value: state.progressRatio,
                    strokeWidth: 6.5,
                    backgroundColor: p.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '%${state.progressPercent}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: p.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GENEL İLERLEME',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: p.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${state.learnedCount} / ${state.totalLetters} Harf',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 9),
                InkWell(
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tamamlananlar',
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                      Row(
                        children: [
                          Text(
                            'İncele',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: p.accent,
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
  }

  Widget _buildHeroActionCard({
    required AppPalette p,
    required String eyebrow,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              p.accent,
              Color.lerp(p.accent, Colors.black, 0.14) ?? p.accent,
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: 0.28),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: p.accentText.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: p.accentText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.accentText.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: p.accentText, size: 23),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondaryCard({
    required AppPalette p,
    required String eyebrow,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.border),
          boxShadow: p.cardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: p.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12.5, color: p.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: p.accent, size: 23),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueCard({
    required AppPalette p,
    required String letter,
    required String handLabel,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
          boxShadow: p.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kaldığın Yerden Devam Et',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  Text(
                    'Sıradaki: $letter Harfi ($handLabel)',
                    style: TextStyle(fontSize: 11.5, color: p.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: p.accent, size: 15),
          ],
        ),
      ),
    );
  }
}
