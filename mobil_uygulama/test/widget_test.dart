import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mobil_uygulama/main.dart';
import 'package:mobil_uygulama/models/letter_info.dart';
import 'package:mobil_uygulama/providers/app_state.dart';
import 'package:mobil_uygulama/services/image_converter.dart';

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

  test('AppState güven eşiği 0.30 ile 0.90 arasında sınırlandırılır', () {
    final state = AppState.instance;
    state.setConfidenceThreshold(0.10);
    expect(state.confidenceThreshold, 0.30);
    state.setConfidenceThreshold(0.99);
    expect(state.confidenceThreshold, 0.90);
    state.setConfidenceThreshold(0.55);
    expect(state.confidenceThreshold, 0.55);
  });

  testWidgets('Uygulama açılış ekranı TİD Asistanı başlığını gösterir',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('TİD Asistanı'), findsOneWidget);
    // SplashScreen zamanlayıcısının test sonunda açık kalmaması için ilerlet
    await tester.pump(const Duration(seconds: 2));
  });
}
