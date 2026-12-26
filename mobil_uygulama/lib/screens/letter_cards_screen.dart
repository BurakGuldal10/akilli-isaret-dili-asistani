import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../providers/app_state.dart';

/// Harf kartlarında el sayısına göre filtreleme seçeneği
enum _HandFilter { all, single, two }

/// Harf ve Kart Ekranı: Tam ekran modern sahne, yüzen eylem barı ve harf şeridi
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
  _HandFilter _filter = _HandFilter.all;
  final ScrollController _stripController = ScrollController();

  List<String> get _filteredLetters {
    if (_filter == _HandFilter.all) return LetterInfo.alphabets;
    final targetHands = _filter == _HandFilter.single ? 1 : 2;
    return LetterInfo.alphabets
        .where((ch) => AppState.instance.getGuide(ch).handCount == targetHands)
        .toList(growable: false);
  }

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

  void _setFilter(_HandFilter next) {
    if (_filter == next) return;
    setState(() {
      _filter = next;
      final list = _filteredLetters;
      if (list.isNotEmpty && !list.contains(_selectedLetter)) {
        _selectedLetter = list.first;
        AppState.instance.setActiveLetter(_selectedLetter);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStripToSelected());
  }

  void _selectLetter(String ch) {
    setState(() => _selectedLetter = ch);
    AppState.instance.setActiveLetter(ch);
    _scrollStripToSelected();
  }

  void _stepLetter(int delta) {
    final list = _filteredLetters;
    if (list.isEmpty) return;
    final idx = list.indexOf(_selectedLetter);
    final baseIdx = idx < 0 ? 0 : idx;
    final nextIdx = (baseIdx + delta) % list.length;
    _selectLetter(list[nextIdx < 0 ? list.length - 1 : nextIdx]);
  }

  void _scrollStripToSelected() {
    if (!_stripController.hasClients) return;
    final idx = _filteredLetters.indexOf(_selectedLetter);
    if (idx < 0) return;
    final target = (idx * 52.0 - 120).clamp(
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
    final filtered = _filteredLetters;
    final info = state.getGuide(_selectedLetter);
    final isLearned = state.isLearned(_selectedLetter);
    final index = filtered.indexOf(_selectedLetter) + 1;
    final singleCount = LetterInfo.alphabets
        .where((ch) => state.getGuide(ch).handCount == 1)
        .length;
    final twoCount = LetterInfo.alphabets.length - singleCount;

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 0.85,
                  colors: [p.glow, Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Üst Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                          ),
                          child: Icon(Icons.chevron_left_rounded, color: p.text),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Harf Kartları',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: state.progressRatio.clamp(0.04, 1.0),
                                  minHeight: 6,
                                  backgroundColor: p.surfaceAlt,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(p.accent),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          '$index / ${filtered.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tek El / Çift El Filtre Çubuğu
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: Row(
                    children: [
                      _filterChip(
                        filter: _HandFilter.all,
                        label: 'Tümü (${LetterInfo.alphabets.length})',
                        p: p,
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        filter: _HandFilter.single,
                        label: 'Tek El ($singleCount)',
                        p: p,
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        filter: _HandFilter.two,
                        label: 'Çift El ($twoCount)',
                        p: p,
                      ),
                    ],
                  ),
                ),

                // Tam Ekran Hero Sahnesi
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
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        child: Container(
                          key: ValueKey(_selectedLetter),
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: p.border),
                            boxShadow: p.cardShadow,
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        info.letter,
                                        style: TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -1,
                                          color: p.accent,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Harfi',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: p.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.accentSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      info.handCount == 1
                                          ? 'Tek El'
                                          : 'Çift El',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              // Büyük El Pozisyonu Görsel Sahnesi
                              Expanded(
                                child: Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: info.assetPath != null
                                        ? const Color(0xFFF4F6FB)
                                        : p.background,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: info.assetPath != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(23),
                                          child: Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: Image.asset(
                                              info.assetPath!,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 84,
                                              height: 84,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                gradient: p.primaryGradient,
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                              ),
                                              child: Text(
                                                info.letter,
                                                style: const TextStyle(
                                                  fontSize: 40,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              '${info.letter} Harfi — El Pozisyonu',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: p.text,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Referans görsel buraya eklenecek',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: p.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                info.tip,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: p.muted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        final wasLearned =
                                            state.isLearned(_selectedLetter);
                                        setState(() {
                                          state.toggleLetterLearned(
                                            _selectedLetter,
                                          );
                                        });
                                        if (!wasLearned) {
                                          ScaffoldMessenger.of(context)
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Harika! $_selectedLetter harfi öğrenildi (+10 XP)',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                duration: const Duration(
                                                  milliseconds: 1400,
                                                ),
                                                backgroundColor:
                                                    const Color(0xFF22C55E),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                              ),
                                            );
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isLearned
                                              ? const Color(0xFF22C55E)
                                              : p.surfaceAlt,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: isLearned
                                                  ? const Color(0xFF15803D)
                                                  : p.border,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          isLearned
                                              ? '✓ Öğrenildi'
                                              : '✓ Öğrendim',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: isLearned
                                                ? Colors.white
                                                : p.text,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 5,
                                    child: GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        widget.onPracticeLetter(_selectedLetter);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: p.primaryGradient,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: p.accent
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 14,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.camera_alt_rounded,
                                              size: 17,
                                              color: Colors.white,
                                            ),
                                            SizedBox(width: 6),
                                            Text(
                                              'Kamerada Dene',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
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

                // Alt Harf Şeridi
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  child: SizedBox(
                    height: 46,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: ListView.separated(
                        controller: _stripController,
                        scrollDirection: Axis.horizontal,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final ch = filtered[idx];
                          final active = ch == _selectedLetter;
                          final learned = state.isLearned(ch);
                          return InkWell(
                            onTap: () => _selectLetter(ch),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active
                                    ? p.accent
                                    : (learned ? p.accentSoft : p.surface),
                                borderRadius: BorderRadius.circular(14),
                                border: active
                                    ? null
                                    : Border.all(color: p.border),
                              ),
                              child: Text(
                                ch,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: active || learned
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? p.accentText
                                      : (learned ? p.accent : p.text),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required _HandFilter filter,
    required String label,
    required AppPalette p,
  }) {
    final selected = _filter == filter;
    return Expanded(
      child: InkWell(
        key: ValueKey('letter_filter_${filter.name}'),
        onTap: () => _setFilter(filter),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? p.primaryGradient : null,
            color: selected ? null : p.surface,
            borderRadius: BorderRadius.circular(14),
            border: selected ? null : Border.all(color: p.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : p.muted,
            ),
          ),
        ),
      ),
    );
  }
}
