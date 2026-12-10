import 'package:flutter/material.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';

/// Harf ve Kart Ekranı (1. Seçenek + Öğrendim Butonu): El görseli öncelikli 23 harf kartı
class LetterCardsScreen extends StatefulWidget {
  final String? initialLetter;
  final ValueChanged<String> onPracticeLetter;

  const LetterCardsScreen({
    super.key,
    this.initialLetter,
    required this.onPracticeLetter,
  });

  @override
  State<LetterCardsScreen> createState() => _LetterCardsScreenState();
}

class _LetterCardsScreenState extends State<LetterCardsScreen> {
  late String _selectedLetter;
  final ScrollController _stripController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedLetter = widget.initialLetter ?? AppState.instance.activeLetter;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStripToSelected());
  }

  @override
  void dispose() {
    _stripController.dispose();
    super.dispose();
  }

  void _selectLetter(String ch) {
    setState(() => _selectedLetter = ch);
    AppState.instance.setActiveLetter(ch);
    _scrollStripToSelected();
  }

  void _stepLetter(int delta) {
    const list = LetterInfo.alphabets;
    final idx = list.indexOf(_selectedLetter);
    final nextIdx = (idx + delta) % list.length;
    _selectLetter(list[nextIdx < 0 ? list.length - 1 : nextIdx]);
  }

  void _scrollStripToSelected() {
    if (!_stripController.hasClients) return;
    final idx = LetterInfo.alphabets.indexOf(_selectedLetter);
    if (idx < 0) return;
    // Her kutu 42px + 8px boşluk = 50px
    final target = (idx * 50.0 - 120).clamp(
      0.0,
      _stripController.position.maxScrollExtent,
    );
    _stripController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final p = state.palette;
    final info = state.getGuide(_selectedLetter);
    final isLearned = state.isLearned(_selectedLetter);
    final index = LetterInfo.alphabets.indexOf(_selectedLetter) + 1;

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Icon(Icons.chevron_left, color: p.text),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Harf Kartları',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$index / ${LetterInfo.alphabets.length}',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: p.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      child: Container(
                        key: ValueKey(_selectedLetter),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: p.border),
                          boxShadow: p.cardShadow,
                        ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.accentSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${info.letter} Harfi',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ),
                            Text(
                              info.handCount == 1 ? 'Tek El' : 'Çift El',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: p.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Öncelikli El Pozisyonu Görseli Alanı
                        Container(
                          width: double.infinity,
                          height: 200,
                          decoration: BoxDecoration(
                            color: p.background,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: p.border),
                          ),
                          child: info.assetPath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.asset(
                                    info.assetPath!,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 68,
                                      height: 68,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: p.accentSoft,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Text(
                                        info.letter,
                                        style: TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w700,
                                          color: p.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '${info.letter} Harfi — El Pozisyonu Görseli',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: p.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Referans görsel buraya eklenecek',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.muted,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          info.tip,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: p.muted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    state.toggleLetterLearned(_selectedLetter);
                                  });
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor:
                                      isLearned ? p.accentSoft : p.background,
                                  foregroundColor:
                                      isLearned ? p.accent : p.text,
                                  side: BorderSide(
                                    color: isLearned ? p.accent : p.border,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  isLearned ? '✓ Öğrenildi' : '✓ Öğrendim',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  widget.onPracticeLetter(_selectedLetter);
                                },
                                style: ElevatedButton.styleFrom(
                                  elevation: 0,
                                  backgroundColor: p.accent,
                                  foregroundColor: p.accentText,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  '◎ Pratik Yap',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Alt kaydırma çubuksuz 23 harf şeridi
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Harf Seç',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: p.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: ListView.separated(
                        controller: _stripController,
                        scrollDirection: Axis.horizontal,
                        itemCount: LetterInfo.alphabets.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final ch = LetterInfo.alphabets[idx];
                          final active = ch == _selectedLetter;
                          final learned = state.isLearned(ch);
                          return InkWell(
                            onTap: () => _selectLetter(ch),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active
                                    ? p.surface
                                    : (learned ? p.accentSoft : p.surface),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: active ? p.accent : p.border,
                                  width: active ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                ch,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: active || learned
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active || learned ? p.accent : p.text,
                                ),
                              ),
                            ),
                          );
                        },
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
  }
}
