import 'package:flutter/foundation.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';
import '../models/word_practice.dart';

/// Uygulama genelindeki tema, kullanıcı oturumu, kamera ve 23 harf ilerleme durumu
class AppState extends ChangeNotifier {
  static final AppState instance = AppState._internal();
  AppState._internal();

  // Tema & Görünüm (Varsayılan: Açık Tema + Canlı Kozmik AI)
  bool _isDarkMode = false;
  AppAccent _accent = AppAccent.cosmic;

  // Oturum Durumu
  bool _isLoggedIn = false;
  String _userName = 'Kullanıcı';
  String _userEmail = '';

  // Kamera & İzin & Model Eşiği
  bool _useFrontCamera = true;
  bool _hasCameraPermission = false;
  double _confidenceThreshold = 0.55;

  // İlerleme & Doğruluk (23 Harf)
  final Set<String> _learnedLetters = {'A', 'B'};
  final Map<String, int> _letterAccuracy = {'A': 95, 'B': 92};
  String _activeLetter = 'C';

  // Kısa Kelime Pratiği Durumu
  WordChallenge? _activeWordChallenge;
  int _wordLetterIndex = 0;
  final List<int> _wordLetterScores = [];
  final Set<String> _completedWords = {};

  bool get isDarkMode => _isDarkMode;
  AppAccent get accent => _accent;
  AppPalette get palette => AppPalette.of(isDark: _isDarkMode, accent: _accent);

  bool get isLoggedIn => _isLoggedIn;
  String get userName => _userName;
  String get userEmail => _userEmail;

  bool get useFrontCamera => _useFrontCamera;
  bool get hasCameraPermission => _hasCameraPermission;
  double get confidenceThreshold => _confidenceThreshold;

  Set<String> get learnedLetters => Set.unmodifiable(_learnedLetters);
  int get learnedCount => _learnedLetters.length;
  int get totalLetters => LetterInfo.alphabets.length;
  double get progressRatio =>
      totalLetters == 0 ? 0 : _learnedLetters.length / totalLetters;
  int get progressPercent => (progressRatio * 100).round();

  String get activeLetter => _activeLetter;

  WordChallenge? get activeWordChallenge => _activeWordChallenge;
  bool get isWordPracticeActive => _activeWordChallenge != null;
  int get wordLetterIndex => _wordLetterIndex;
  List<int> get wordLetterScores => List.unmodifiable(_wordLetterScores);
  Set<String> get completedWords => Set.unmodifiable(_completedWords);
  int get completedWordCount => _completedWords.length;

  int get wordAverageAccuracy {
    if (_wordLetterScores.isEmpty) return 0;
    final sum = _wordLetterScores.fold<int>(0, (acc, v) => acc + v);
    return (sum / _wordLetterScores.length).round();
  }

  bool isWordCompleted(String word) => _completedWords.contains(word);

  String get nextUnlearnedLetter {
    for (final ch in LetterInfo.alphabets) {
      if (!_learnedLetters.contains(ch)) return ch;
    }
    return LetterInfo.alphabets.first;
  }

  int get averageAccuracy {
    if (_learnedLetters.isEmpty) return 0;
    int sum = 0;
    for (final ch in _learnedLetters) {
      sum += _letterAccuracy[ch] ?? 85;
    }
    return (sum / _learnedLetters.length).round();
  }

  int accuracyFor(String letter) => _letterAccuracy[letter] ?? 85;

  bool isLearned(String letter) => _learnedLetters.contains(letter);

  LetterInfo getGuide(String letter) {
    return LetterInfo.guides[letter] ??
        LetterInfo(
          letter: letter,
          handCount: 1,
          tip: 'Elinizi kamera çerçevesinin ortasında net görünecek şekilde tutun.',
        );
  }

  void toggleDarkMode(bool value) {
    if (_isDarkMode != value) {
      _isDarkMode = value;
      notifyListeners();
    }
  }

  void setAccent(AppAccent newAccent) {
    if (_accent != newAccent) {
      _accent = newAccent;
      notifyListeners();
    }
  }

  void setActiveLetter(String letter) {
    if (LetterInfo.alphabets.contains(letter) && _activeLetter != letter) {
      _activeLetter = letter;
      notifyListeners();
    }
  }

  void toggleLetterLearned(String letter) {
    if (_learnedLetters.contains(letter)) {
      _learnedLetters.remove(letter);
    } else {
      _learnedLetters.add(letter);
      _letterAccuracy.putIfAbsent(letter, () => 90);
    }
    notifyListeners();
  }

  void markLetterLearned(String letter, {int accuracy = 92}) {
    _learnedLetters.add(letter);
    _letterAccuracy[letter] = accuracy;
    notifyListeners();
  }

  /// Kısa kelime pratiği oturumu başlatır ve ilk harfi aktif eder.
  void startWordPractice(WordChallenge challenge) {
    final letters = challenge.letters;
    if (letters.isEmpty) return;
    _activeWordChallenge = challenge;
    _wordLetterIndex = 0;
    _wordLetterScores.clear();
    _activeLetter = letters.first;
    notifyListeners();
  }

  /// Aktif kelime pratiğinden çıkıp standart tek harf moduna döner.
  void exitWordPractice() {
    if (_activeWordChallenge == null) return;
    _activeWordChallenge = null;
    _wordLetterIndex = 0;
    _wordLetterScores.clear();
    notifyListeners();
  }

  /// Kelimedeki mevcut harfin doğru algılandığını kaydeder.
  /// Kelimenin son harfi de tamamlandıysa `true` döndürür.
  bool recordWordLetterSuccess({required int accuracy}) {
    final challenge = _activeWordChallenge;
    if (challenge == null) return false;
    final letters = challenge.letters;
    if (_wordLetterIndex >= letters.length) return true;

    _wordLetterScores.add(accuracy);
    final isLast = _wordLetterIndex >= letters.length - 1;
    if (isLast) {
      _completedWords.add(challenge.word);
      _wordLetterIndex = letters.length;
      notifyListeners();
      return true;
    }

    _wordLetterIndex += 1;
    _activeLetter = letters[_wordLetterIndex];
    notifyListeners();
    return false;
  }

  /// Sıradaki kelime görevini seçip başlatır.
  WordChallenge startNextWordChallenge() {
    const all = WordPracticeCatalog.challenges;
    final currentWord = _activeWordChallenge?.word;
    final currentIdx =
        currentWord == null ? -1 : all.indexWhere((c) => c.word == currentWord);

    WordChallenge next = all[(currentIdx + 1) % all.length];
    for (int offset = 1; offset <= all.length; offset++) {
      final candidate = all[(currentIdx + offset) % all.length];
      if (!_completedWords.contains(candidate.word)) {
        next = candidate;
        break;
      }
    }

    startWordPractice(next);
    return next;
  }

  void setUseFrontCamera(bool value) {
    if (_useFrontCamera != value) {
      _useFrontCamera = value;
      notifyListeners();
    }
  }

  void setConfidenceThreshold(double value) {
    final clamped = value.clamp(0.30, 0.90);
    if ((_confidenceThreshold - clamped).abs() > 0.001) {
      _confidenceThreshold = clamped;
      notifyListeners();
    }
  }

  void grantCameraPermission() {
    _hasCameraPermission = true;
    notifyListeners();
  }

  void signInWithProvider({required String provider}) {
    _isLoggedIn = true;
    _userName = provider == 'Apple' ? 'Mehmet' : 'Mehmet';
    _userEmail = provider == 'Apple'
        ? 'mehmet@icloud.com'
        : 'mehmet@gmail.com';
    notifyListeners();
  }

  void signOut() {
    _isLoggedIn = false;
    notifyListeners();
  }

  void deleteAccount() {
    _isLoggedIn = false;
    _learnedLetters.clear();
    _letterAccuracy.clear();
    _activeWordChallenge = null;
    _wordLetterIndex = 0;
    _wordLetterScores.clear();
    _completedWords.clear();
    _activeLetter = LetterInfo.alphabets.first;
    notifyListeners();
  }
}
