import 'package:flutter/foundation.dart';
import '../core/app_theme.dart';
import '../models/letter_info.dart';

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
    _activeLetter = LetterInfo.alphabets.first;
    notifyListeners();
  }
}
