import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../providers/app_state.dart';
import 'completed_letters_screen.dart';
import 'letter_cards_screen.dart';

/// Ana Sayfa (Home): Dairesel yüzdelik ilerleme kartı, 2 ana eylem ve kaldığın yerden devam et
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(state, p),
                const SizedBox(height: 20),
                _buildProgressCard(context, state, p),
                const SizedBox(height: 14),
                _buildPrimaryCard(
                  p: p,
                  eyebrow: 'Adım Adım',
                  title: 'Harf Kartları',
                  subtitle: '23 harflik TİD rehberini keşfet',
                  icon: Icons.style_outlined,
                  filled: true,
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
                _buildPrimaryCard(
                  p: p,
                  eyebrow: 'Canlı Tanıma',
                  title: 'Kamerayla Pratik',
                  subtitle: 'İşaretlerini gerçek zamanlı test et',
                  icon: Icons.camera_alt_outlined,
                  filled: false,
                  onTap: onOpenPractice,
                ),
                const SizedBox(height: 14),
                _buildContinueCard(
                  context: context,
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
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: 15,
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
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
              ],
            ),
          ],
        ),
        InkWell(
          onTap: onOpenSettings,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.settings_outlined, size: 20, color: p.muted),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    value: state.progressRatio,
                    strokeWidth: 6,
                    backgroundColor: p.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '%${state.progressPercent}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GENEL İLERLEME',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: p.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${state.learnedCount} / ${state.totalLetters} Harf',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 8),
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
                      Text(
                        'İncele ›',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.accent,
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
  }

  Widget _buildPrimaryCard({
    required AppPalette p,
    required String eyebrow,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final bg = filled ? p.accent : p.surface;
    final fg = filled ? p.accentText : p.text;
    final subColor = filled ? p.accentText.withValues(alpha: 0.82) : p.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: filled ? null : Border.all(color: p.border),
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
                      letterSpacing: 0.6,
                      color: subColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: subColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: filled
                    ? Colors.white.withValues(alpha: 0.18)
                    : p.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: filled ? p.accentText : p.accent,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueCard({
    required BuildContext context,
    required AppPalette p,
    required String letter,
    required String handLabel,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kaldığın Yerden Devam Et',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  Text(
                    'Sıradaki: $letter Harfi ($handLabel)',
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: p.accent, size: 20),
          ],
        ),
      ),
    );
  }
}
