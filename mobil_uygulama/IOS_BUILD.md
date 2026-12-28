# iOS (iPhone) Derleme ve Kurulum Rehberi

Bu proje **iOS 16.0+** hedefleyecek şekilde yapılandırılmıştır (`flutter_onnxruntime 1.10.0` / ONNX Runtime 1.28.0 gereksinimi).

> Not: Fiziksel iPhone veya `.ipa` derlemesi macOS + Xcode gerektirir. Mac bilgisayarınız yoksa aşağıdaki **Windows + Codemagic (veya GitHub Actions) + Sideloadly** yöntemini kullanabilirsiniz.

## 0. Mac Olmadan Kurulum (Windows + Bulut Mac Derleme + Sideloadly)

### Codemagic (Önerilen — Aylık 500 dk Ücretsiz Mac M2)

1. `https://codemagic.io` adresine GitHub hesabıyla giriş yapın.
2. **Add application** > `BurakGuldal10/akilli-isaret-dili-asistani` reposunu seçin > **Flutter App (via codemagic.yaml)** seçin.
3. **Start new build** > dal olarak `mobil`, iş akışı olarak `ios-unsigned-ipa` seçip başlatın.
4. Derleme tamamlanınca **Artifacts** alanından `tid_asistani_unsigned.ipa` dosyasını indirip aşağıdaki Sideloadly adımlarıyla iPhone'a kurun.

### GitHub Actions Alternatifi

- GitHub reposunda **Actions > Build Unsigned iOS IPA** iş akışını açın (`mobil` dalına her push ile otomatik çalışır veya **Run workflow** ile elle tetiklenebilir).
- Derleme bitince **Artifacts** bölümünden `tid-asistani-unsigned-ipa` arşivini indirip içindeki `tid_asistani_unsigned.ipa` dosyasını çıkarın.

### Sideloadly ile iPhone'a Kurulum (Windows)

1. Windows bilgisayarınıza resmi **iTunes** (Microsoft Store dışı Apple sürümü) ve **Sideloadly** (`https://sideloadly.io`) kurun.
2. iPhone'u USB ile bağlayın, telefonda **Bu Bilgisayara Güven** onayını verin.
3. Sideloadly içinde:
   - `IPA` alanına `tid_asistani_unsigned.ipa` dosyasını sürükleyin.
   - `Apple account` alanına Apple ID'nizi yazın ve **Start** butonuna basın.
4. Kurulum sonrası iPhone'da:
   - **Ayarlar > Genel > VPN ve Aygıt Yönetimi** bölümünden kendi Apple ID profilinize **Güven** verin.
   - iOS 16+ için **Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu** açık olmalıdır.
5. Not: Ücretsiz Apple ID ile kurulan uygulamalar 7 günde bir Sideloadly üzerinden (Wi-Fi otomatik yenileme destekli) yenilenir.

## 1. Gereksinimler (macOS)

- macOS 14+ ve Xcode 15/16+
- Flutter 3.41+
- CocoaPods (`brew install cocoapods` veya `sudo gem install cocoapods`)
- Apple Developer hesabı (ücretsiz Apple ID ile de kendi iPhone'unuza 7 günlük debug kurulumu yapabilirsiniz)

## 2. Swift Package Manager (SPM) Açma (Önerilen)

`flutter_onnxruntime 1.10.0`, iOS üzerinde Swift Package Manager kullanır (Microsoft'un CocoaPods binary indirme kesintisinden etkilenmez; `permission_handler_apple` gibi CocoaPods paketleri `ios/Podfile` üzerinden hibrit olarak kurulmaya devam eder):

```bash
flutter config --enable-swift-package-manager
```

## 3. Bağımlılıkları Yükleme

```bash
cd mobil_uygulama
flutter pub get
cd ios
pod install --repo-update
cd ..
```

## 4. Xcode İmzalama (Signing) Ayarı

1. `mobil_uygulama/ios/Runner.xcworkspace` dosyasını Xcode ile açın.
2. Sol panelden **Runner** > **Signing & Capabilities** sekmesine girin.
3. **Automatically manage signing** seçili olduğundan emin olun.
4. **Team** alanından kendi Apple hesabınızı seçin.
5. Gerekirse **Bundle Identifier** (`com.tidasistani.app`) alanını benzersiz bir kimlikle güncelleyin.

## 5. Fiziksel iPhone'da Çalıştırma

iPhone'u USB ile bağlayın, cihazda **Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu** açık olsun:

```bash
flutter devices
flutter run -d <IPHONE_DEVICE_ID>
```

TestFlight / App Store paketi için:

```bash
flutter build ipa --release
```
