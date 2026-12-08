# TİD Asistanı — Sonraki Adımlar ve Geliştirme Planı

Bu plan, `mobil` branch'inde kurulan 9 ekranlı sade Flutter UI/UX mimarisinin ardından, uygulamanın çalışır ve yayına hazır hale getirilmesi için izlenecek adımları içerir.

---

## Mevcut Durum Özeti
- **Tamamlananlar:** 9 ekranlı sade Flutter arayüz mimarisi (`mobil_uygulama/lib/`), Adaçayı varsayılanlı çoklu renk/Gece-Gündüz teması, 23 harflik TİD model yapısı, statik analiz (`flutter analyze` sıfır hata).
- **Bekleyenler:** El referans görselleri, gerçek kamera önizlemesi, cihaz içi (on-device) yapay zekâ modeli, kalıcı veri depolama, Apple/Google kimlik doğrulama ve test/mağaza hazırlığı.

---

## Faz 1: Harf Görsellerinin Eklenmesi ve Canlı UI Doğrulaması
1. **23 Harf Görselinin Hazırlanması:**
   - Türkçe özel harfler (`Ç, Ğ, İ, Ö, Ş, Ü`) hariç 23 harfin el pozisyonu görsellerinin `mobil_uygulama/assets/letters/` klasörüne (`A.png`, `B.png`, ... formatında) eklenmesi.
   - `pubspec.yaml` içinde `assets/letters/` yolunun tanımlanması.
   - `lib/models/letter_info.dart` içindeki her harfe `assetPath` değerinin bağlanması.
2. **Görsel ve Erişilebilirlik Kontrolü:**
   - Uygulamanın emülatör/cihazda (`flutter run`) çalıştırılarak 9 ekranın tamamının, tema ve 5 vurgu rengi geçişlerinin test edilmesi.
   - `flutter_a11y_agent` ile kontrast, yazı boyutu ve dokunma hedeflerinin (WCAG) denetlenmesi.

---

## Faz 2: Gerçek Kamera Akışı ve İzin Yönetimi — `[Gerçekleştirildi]`
1. **Platform İzinlerinin Tanımlanması:**
   - **Android:** `android/app/src/main/AndroidManifest.xml` içinde `CAMERA` izni doğrulandı.
   - **iOS:** `ios/Runner/Info.plist` içine `NSCameraUsageDescription` açıklaması eklendi.
2. **İzin ve Kamera Bağlantısı:**
   - `permission_handler` paketi `CameraPermissionDialog` ile bağlandı (kalıcı ret durumunda `openAppSettings` ile ayarlara yönlendirme ve web platformu için güvenli geçiş eklendi).
   - `camera` paketi kullanılarak `RecognitionScreen` içinde gerçek `CameraPreview`, yaşam döngüsü (`WidgetsBindingObserver`) ve ön/arka kamera değiştirme işlevi entegre edildi.

---

## Faz 3: Cihaz İçi (On-Device) Yapay Zekâ Modelinin Gömülmesi
1. **Sunucu Bağımlılığının Temizlenmesi:**
   - Model cihaz içinde çalışacağı için `pubspec.yaml`'daki `socket_io_client` bağımlılığının ve kullanılmayan eski servislerin temizlenmesi.
2. **El Tespiti ve Sınıflandırma Hattı:**
   - Kamera karelerinden el eklem noktalarını (21 veya 42/84 landmark) çıkaran cihaz içi MediaPipe Hand Landmarker entegrasyonu.
   - 23 harflik sınıflandırma modelinin `.tflite` formatına dönüştürülüp `mobil_uygulama/assets/models/` altına eklenmesi ve `tflite_flutter` ile çalıştırılması.
3. **Canlı Tahmin Arayüzü:**
   - `RecognitionScreen` alt kartında gerçek algılanan harf ve eşleşme yüzdesinin gösterilmesi.
   - Belirli bir güven eşiği (örn. %80+) birkaç kare üst üste tutturulduğunda harfin otomatik olarak `AppState.markLetterLearned` ile tamamlandı işaretlenmesi.

---

## Faz 4: Kalıcı Yerel Depolama (Persistence)
- `shared_preferences` (veya `hive`) paketi eklenerek şu verilerin cihazda kalıcı saklanması:
  - Seçili tema modu (`isDarkMode`) ve vurgu rengi (`AppAccent`)
  - Kamera tercihi (`useFrontCamera`)
  - Öğrenilen harfler listesi ve her harfin en yüksek doğruluk oranı
  - Son kalınan aktif harf

---

## Faz 5: Kimlik Doğrulama (Apple & Google) ve Hesap Yönetimi
1. **Sosyal Giriş Entegrasyonu:**
   - `google_sign_in` ve `sign_in_with_apple` paketlerinin (veya bulut senkronizasyonu istenirse Firebase Auth'un) `LoginScreen` butonlarına bağlanması.
2. **Hesap Çıkış ve Silme:**
   - `SettingsScreen`'deki **Çıkış Yap** işleminin aktif oturumu sonlandırması.
   - `DeleteAccountSheet` onayından sonra yerel ilerleme verilerinin temizlenmesi ve hesap silme akışının çalıştırılması.

---

## Faz 6: Test, İkon Üretimi ve Mağaza (Store) Hazırlığı
1. **Otomatik Testler:**
   - `AppState`, `LetterInfo` (23 harf) ve temel ekran akışları için widget/birim testlerinin (`flutter test`) yazılması.
2. **Uygulama İkonu ve Splash:**
   - Onaylanan **Kare Tarama + El İskeleti** logosunun yüksek çözünürlüklü PNG olarak üretilip `flutter_launcher_icons` ile Android ve iOS uygulama ikonlarına dönüştürülmesi.
   - Native splash ekranının `Splash 3` tasarımına uygun yapılandırılması.
3. **Sürüm Derlemesi (Release):**
   - Android (`flutter build appbundle`) ve iOS (`flutter build ipa`) release testlerinin yapılması.
