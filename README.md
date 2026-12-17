# Günlük

Kişisel günlük uygulaması (yalnızca Android). Her günün ayrı sayfası var; yazı, fotoğraf, sesli not, konum, tepki, favori, arama, istatistik, günlük hatırlatıcı, kilit ve yedekleme içerir. Tüm veriler sadece telefonunda durur.

> Bu klasörde `flutter create` henüz çalıştırılmadı. Aşağıdaki adımları sırayla yap.

## 1. Gerekli programları kur (Windows)

1. **Flutter SDK**
   - https://docs.flutter.dev/get-started/install/windows/mobile adresinden Flutter SDK zip'ini indir.
   - `C:\src\flutter` gibi **boşluksuz ve Türkçe karaktersiz** bir klasöre çıkar (ör. `C:\src\flutter`). `Program Files` içine koyma.
   - Başlat menüsünde "Ortam değişkenleri" ara → **Path** değişkenine `C:\src\flutter\bin` ekle → Tamam.
   - Yeni bir PowerShell aç ve `flutter --version` yaz. Sürüm çıkıyorsa tamam.
2. **Git for Windows**: https://git-scm.com/download/win (Flutter bunu ister; kurulumda her şeyi varsayılan bırak).
3. **Android Studio**: https://developer.android.com/studio
   - Kurulumda "Standard" seç. İlk açılışta Android SDK'nın indirilmesini bekle.
   - Android Studio → **More Actions → SDK Manager → SDK Tools** sekmesinde **Android SDK Command-line Tools (latest)** kutusunu işaretle → Apply.
4. PowerShell'de:
   ```
   flutter doctor --android-licenses
   ```
   Çıkan sorulara `y` yaz.
5. `flutter doctor` çalıştır. Android toolchain satırında yeşil tik görmelisin (Chrome / Visual Studio uyarıları bizi ilgilendirmez).

## 2. Telefonu hazırla (USB hata ayıklama)

1. Telefon → **Ayarlar → Telefon hakkında → Yapı numarası**na 7 kez bas ("Geliştirici oldunuz" yazar).
2. **Ayarlar → Geliştirici seçenekleri → USB hata ayıklama**yı aç.
3. Telefonu USB ile bilgisayara bağla. Telefonda çıkan "USB hata ayıklamaya izin ver" sorusunu onayla.
4. `flutter devices` yaz; telefonun listede görünmeli.

## 3. Projeyi hazırla

Bu klasörde (`gunluk`) PowerShell aç ve sırayla çalıştır:

```
flutter create --org com.berkay --project-name gunluk --platforms android .
```
Bu komut eksik Android dosyalarını oluşturur; benim yazdığım dosyaların (AndroidManifest.xml, MainActivity.kt, lib/ ...) üzerine **yazmaz**.

Sonra Android ayarını yamala (minSdk 24 + gerekli "desugaring"):

```
powershell -ExecutionPolicy Bypass -File .\setup_android.ps1
```
(Git Bash kullanıyorsan: `bash setup_android.sh`.) Script güvenle birden çok kez çalıştırılabilir.

Paketleri indir:

```
flutter pub get
```

## 4. Çalıştır

Telefon bağlıyken:

```
flutter run
```

İlk derleme birkaç dakika sürebilir. Uygulama açılınca izin sorularına (mikrofon, konum, bildirim, kamera) "İzin ver" de.

## 5. APK al (telefona kalıcı kur)

```
flutter build apk --release
```

Dosya: `build\app\outputs\flutter-apk\app-release.apk`. Bunu telefona atıp açarak kurabilirsin (bilinmeyen kaynaklardan yüklemeye izin vermen gerekebilir).

## Kullanım ipuçları

- Ana ekranda sağa kaydırınca önceki günlere gidersin; son sayfa bugündür.
- Bir yazıya **çift dokun**: tepki. **Basılı tut**: tepki / favori / düzenle / kopyala / sil.
- Mikrofon düğmesi: konuşarak yazar. Dalga düğmesi: sesli not kaydeder.
- Uygulama simgesine basılı tutunca "Hızlı yaz" ve "Sesli not" kısayolları çıkar.
- Ayarlar'dan: kilit, yazı boyutu, tepki emojileri, hatırlatıcı saati, yedek al / geri yükle.
- **Yedek al**: zip dosyası oluşturur ve paylaşım menüsünü açar (Drive'a, e-postaya vb. gönder). **Yedekten geri yükle**: bu zip'i seç; aynı yazılar ikinci kez eklenmez.

## Sorun giderme

- **`flutter` komutu bulunamadı**: Path'e `...\flutter\bin` eklediğinden ve PowerShell'i yeniden açtığından emin ol.
- **Telefon görünmüyor**: Kabloyu değiştir, USB modunu "Dosya aktarımı" yap, telefondaki izin penceresini onayla.
- **Derleme hatası: `desugar` / `minSdk`**: `setup_android.ps1`'i çalıştırmadın demektir; çalıştır, sonra `flutter clean` ve `flutter run`.
  Elle yapmak istersen `android/app/build.gradle.kts` içinde:
  - `minSdk = 24`
  - `compileOptions { isCoreLibraryDesugaringEnabled = true ... }`
  - dosyanın sonuna `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }`
- **Sesle yazma çalışmıyor**: Telefonda Google uygulamasının / Google ses tanıma servisinin kurulu ve Türkçe dilinin indirilmiş olması gerekir.
- **Kilit açılmıyor**: Telefonda ekran kilidi (PIN / desen / parmak izi) ayarlı değilse uygulama kilidi zaten atlanır.

## Görünümü değiştirmek

Tüm renkler, yazı tipi, boyutlar ve boşluklar tek dosyada: `lib/theme/app_theme.dart` (`AppTokens`).

Şu anki tasarım **"Küçük ve sönük"**: #0E1013 zemin, nötr griler, açık gri yazılar, küçük boyutlar, alt menü çubuğu, yazılar Newsreader (serif), saatler IBM Plex Mono. Yazı tipleri `assets/fonts` içinde, internet gerekmez (OFL lisanslı).

## İlk derlemede hata çıkarsa

Kod, Flutter olmayan bir ortamda yazıldı ve hiç derlenmedi. İlk `flutter run`'da ufak hatalar çıkabilir. Kırmızı hata mesajını olduğu gibi kopyalayıp Claude'a yapıştır, düzeltelim.

- **"You need to use a Theme.AppCompat theme"**: `android/app/src/main/res/values/styles.xml` içinde `LaunchTheme`'in `parent` değerini `Theme.AppCompat.Light.NoActionBar` yap.
