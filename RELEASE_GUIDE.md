# Bullseye Arc — Android & iOS Yayın Rehberi (v1.0.0)

Uygulama paket kimliği: `com.bullseyearc.bullseye_arc`  
Sürüm: `1.0.0+1` (`pubspec.yaml`)

---

## 1. Android (Google Play) — Bu Windows Bilgisayardan

1. **Android Studio Kurulumu:**
   - Android Studio'yu kurun, SDK Manager'dan **Android SDK** ve **Android SDK Command-line Tools** paketlerini indirin.
   - Yeni bir terminalde lisansları onaylayın:
     ```powershell
     flutter doctor --android-licenses
     ```

2. **Release İmza Anahtarı (Keystore) Oluşturma:**
   ```powershell
   keytool -genkey -v -keystore android\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   - `android\key.properties.example` dosyasını `android\key.properties` olarak kopyalayıp şifrelerinizi girin (`key.properties` ve `*.jks` `.gitignore` içindedir, GitHub'a gönderilmez).

3. **Mağaza Paketi (`.aab`) ve Test `.apk` Derleme:**
   ```powershell
   flutter build apk --release        # Kendi Android telefonunuzda test etmek için
   flutter build appbundle --release  # Google Play Console'a yüklenecek dosya
   ```
   - Çıktı: `build\app\outputs\bundle\release\app-release.aab`

4. **Google Play Console'a Yükleme:**
   - Uygulama ikonu: `assets\icon\app_icon_1024.png` (Play Console 512×512 veya 1024×1024 kabul eder).
   - Gizlilik Politikası URL'si: `web/privacy.html` dosyasını GitHub Pages (veya kendi siteniz) üzerinden yayınlayıp bağlantısını girin.

---

## 2. iOS (App Store / TestFlight) — Windows Üzerinden (Mac Olmadan)

1. **Apple Developer Program** (yıllık $99) hesabınızı oluşturun ve App Store Connect'te yeni uygulama açın (Bundle ID: `com.bullseyearc.bullseyeArc`).
2. Bu projeyi özel bir **GitHub** deposuna yükleyin (`git init`, `git add .`, `git commit -m "v1.0.0 release"`).
3. **[Codemagic](https://codemagic.io)** hesabınızı GitHub deponuza bağlayın:
   - Depodaki hazır `codemagic.yaml` otomatik algılanır.
   - Codemagic ayarlarından **App Store Connect API Key** bağlantısını ekleyin.
   - `ios-app-store` iş akışını başlatın — buluttaki Mac M2 sunucusu `flutter analyze`, `flutter test` ve `flutter build ipa --release` çalıştırıp uygulamayı otomatik olarak **TestFlight**'a gönderir.
4. iPhone'unuzda TestFlight ile test edip App Store incelemesine gönderin (`ITSAppUsesNonExemptEncryption = false` şimdiden `ios/Runner/Info.plist` içine eklendi).

---

## 3. İsteğe Bağlı: İleride AdMob Reklam Açmak
Şu an App Store / Play Store uyumluluğu için sahte reklam butonu kapalıdır (`ENABLE_ADS=false`), oyuncular biriktirdikleri **30 Altın** ile devam edebilir. İleride `google_mobile_ads` bağladığınızda şu bayrakla derleyebilirsiniz:
```powershell
flutter build appbundle --release --dart-define=ENABLE_ADS=true
```
