import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mobil_uygulama/main.dart';
import 'package:mobil_uygulama/models/letter_info.dart';
import 'package:mobil_uygulama/models/word_practice.dart';
import 'package:mobil_uygulama/providers/app_state.dart';
import 'package:mobil_uygulama/screens/home_screen.dart';
import 'package:mobil_uygulama/screens/letter_cards_screen.dart';
import 'package:mobil_uygulama/services/image_converter.dart';
import 'package:mobil_uygulama/services/onnx_inference_service.dart';

void main() {
  test('23 harf listesi Türkçe özel karakterleri içermez ve rehberle eşleşir', () {
    expect(LetterInfo.alphabets.length, 23);
    for (final forbidden in ['Ç', 'Ğ', 'İ', 'Ö', 'Ş', 'Ü']) {
      expect(LetterInfo.alphabets.contains(forbidden), isFalse);
    }
    for (final letter in LetterInfo.alphabets) {
      expect(LetterInfo.guides.containsKey(letter), isTrue);
    }
  });

  test('imageToNchwTensor 224x224 NCHW ve ImageNet normalizasyonu uygular', () {
    final whiteImage = img.Image(width: 300, height: 200);
    for (int y = 0; y < 200; y++) {
      for (int x = 0; x < 300; x++) {
        whiteImage.setPixelRgb(x, y, 255, 255, 255);
      }
    }

    final tensor = imageToNchwTensor(whiteImage, cropFraction: 0.72);
    expect(tensor.length, 3 * 224 * 224);

    // Beyaz piksel (1.0) için (1.0 - mean) / std
    expect(tensor[0], closeTo((1.0 - 0.485) / 0.229, 0.01));
    expect(tensor[224 * 224], closeTo((1.0 - 0.456) / 0.224, 0.01));
    expect(tensor[2 * 224 * 224], closeTo((1.0 - 0.406) / 0.225, 0.01));
  });

  test('convertEncodedBytesToTensorCandidates ön kamera aynalama ve çift aday üretir', () {
    // Sol yarısı kırmızı (255,0,0), sağ yarısı mavi (0,0,255) 224x224 görsel
    final splitImage = img.Image(width: 224, height: 224);
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        if (x < 112) {
          splitImage.setPixelRgb(x, y, 255, 0, 0);
        } else {
          splitImage.setPixelRgb(x, y, 0, 0, 255);
        }
      }
    }
    final pngBytes = Uint8List.fromList(img.encodePng(splitImage));

    final candidates = convertEncodedBytesToTensorCandidates({
      'bytes': pngBytes,
      'mirrorHorizontal': true,
      'includeMirroredCandidate': true,
      'cropFraction': 1.0,
    });

    expect(candidates, isNotNull);
    expect(candidates!.length, 2);

    const stride = 224 * 224;
    // Birincil tensör aynalanmış olduğu için sol üst piksel (0,0) artık mavi olmalı
    final mirrored = candidates[0];
    expect(mirrored[0], closeTo((0.0 - 0.485) / 0.229, 0.01)); // R=0
    expect(mirrored[2 * stride], closeTo((1.0 - 0.406) / 0.225, 0.01)); // B=1

    // İkinci aday aynasız olduğu için sol üst piksel (0,0) kırmızı kalmalı
    final unmirrored = candidates[1];
    expect(unmirrored[0], closeTo((1.0 - 0.485) / 0.229, 0.01)); // R=1
    expect(unmirrored[2 * stride], closeTo((0.0 - 0.406) / 0.225, 0.01)); // B=0
  });

  test('AppState güven eşiği 0.30 ile 0.90 arasında sınırlandırılır', () {
    final state = AppState.instance;
    state.setConfidenceThreshold(0.10);
    expect(state.confidenceThreshold, 0.30);
    state.setConfidenceThreshold(0.99);
    expect(state.confidenceThreshold, 0.90);
    state.setConfidenceThreshold(0.55);
    expect(state.confidenceThreshold, 0.55);
  });

  test('buildTopPredictions en yuksek 3 sinifi azalan sirada dondurur', () {
    final labels = ['A', 'B', 'C', 'D', 'E'];
    final scores = [0.05, 0.62, 0.10, 0.20, 0.03];

    final top3 = OnnxInferenceService.buildTopPredictions(labels, scores);
    expect(top3.length, 3);
    expect(top3[0].letter, 'B');
    expect(top3[0].confidencePercent, 62);
    expect(top3[1].letter, 'D');
    expect(top3[1].confidencePercent, 20);
    expect(top3[2].letter, 'C');
    expect(top3[2].confidencePercent, 10);
  });

  testWidgets('Uygulama açılış ekranı TİD Asistanı başlığını gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('TİD Asistanı'), findsOneWidget);
    // SplashScreen zamanlayıcısının test sonunda açık kalmaması için ilerlet
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('HomeScreen 23 harf izgarasini gosterir ve harfe basinca pratigi acar',
      (WidgetTester tester) async {
    final prevLetter = AppState.instance.activeLetter;
    bool openedPractice = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            onOpenPractice: () => openedPractice = true,
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    for (final ch in LetterInfo.alphabets) {
      expect(find.byKey(ValueKey('home_letter_$ch')), findsOneWidget);
    }

    final targetFinder = find.byKey(const ValueKey('home_letter_K'));
    await tester.ensureVisible(targetFinder);
    await tester.tap(targetFinder);
    await tester.pump();

    expect(AppState.instance.activeLetter, 'K');
    expect(openedPractice, isTrue);

    AppState.instance.setActiveLetter(prevLetter);
  });

  testWidgets('LetterCardsScreen tek el / cift el filtresini uygular',
      (WidgetTester tester) async {
    final prevLetter = AppState.instance.activeLetter;

    await tester.pumpWidget(
      MaterialApp(
        home: LetterCardsScreen(
          initialLetter: 'A',
          onPracticeLetter: (_) {},
        ),
      ),
    );

    expect(find.text('1 / 23'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('letter_filter_single')));
    await tester.pumpAndSettle();

    // Tek el filtresinde 7 harf (C, I, J, L, O, U, V) ve ilk harf C secili olmali
    expect(find.text('1 / 7'), findsOneWidget);
    expect(AppState.instance.activeLetter, 'C');

    await tester.tap(find.byKey(const ValueKey('letter_filter_two')));
    await tester.pumpAndSettle();

    expect(find.text('1 / 16'), findsOneWidget);
    expect(AppState.instance.activeLetter, 'A');

    AppState.instance.setActiveLetter(prevLetter);
  });

  test('WordPracticeCatalog tum harfleri 23 harflik alfabede bulunur ve oturum ilerler', () {
    for (final challenge in WordPracticeCatalog.challenges) {
      expect(challenge.letters.length, greaterThanOrEqualTo(2));
      for (final ch in challenge.letters) {
        expect(LetterInfo.alphabets.contains(ch), isTrue);
      }
    }

    final state = AppState.instance;
    final prevLetter = state.activeLetter;

    const elChallenge = WordChallenge(word: 'EL', hint: 'Test', level: 'Kolay');
    state.startWordPractice(elChallenge);
    expect(state.isWordPracticeActive, isTrue);
    expect(state.activeLetter, 'E');
    expect(state.wordLetterIndex, 0);

    final done1 = state.recordWordLetterSuccess(accuracy: 90);
    expect(done1, isFalse);
    expect(state.activeLetter, 'L');
    expect(state.wordLetterIndex, 1);

    final done2 = state.recordWordLetterSuccess(accuracy: 80);
    expect(done2, isTrue);
    expect(state.isWordCompleted('EL'), isTrue);
    expect(state.wordAverageAccuracy, 85);

    state.exitWordPractice();
    expect(state.isWordPracticeActive, isFalse);
    state.setActiveLetter(prevLetter);
  });

  testWidgets('HomeScreen kisa kelime seciciyi acar ve secilen kelimeyi baslatir',
      (WidgetTester tester) async {
    final prevLetter = AppState.instance.activeLetter;
    bool openedPractice = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            onOpenPractice: () => openedPractice = true,
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    final btnFinder = find.byKey(const ValueKey('home_word_practice_btn'));
    await tester.ensureVisible(btnFinder);
    await tester.tap(btnFinder);
    await tester.pumpAndSettle();

    final elFinder = find.byKey(const ValueKey('word_option_EL'));
    expect(elFinder, findsOneWidget);
    await tester.tap(elFinder);
    await tester.pumpAndSettle();

    expect(AppState.instance.isWordPracticeActive, isTrue);
    expect(AppState.instance.activeWordChallenge?.word, 'EL');
    expect(AppState.instance.activeLetter, 'E');
    expect(openedPractice, isTrue);

    AppState.instance.exitWordPractice();
    AppState.instance.setActiveLetter(prevLetter);
  });
}
