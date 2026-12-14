# Android APK Nasıl Üretilir

İki yol var. İkisi de ücretsiz.

## Yol 1 — GitHub ile otomatik (bilgisayara kurulum gerekmez)
Proje içindeki `.github/workflows/android.yml`, kod GitHub'a her yüklendiğinde:
1. Godot 4.3'ü ve dışa aktarma şablonlarını indirir,
2. testleri çalıştırır,
3. `Peridrama-debug.apk` dosyasını üretir.

Adımlar:
1. github.com'da ücretsiz hesap aç, **New repository** ile boş bir depo oluştur (gizli olabilir).
2. Bu klasörün **içindekileri** depoya yükle (GitHub Desktop en kolayı; web'den sürükle-bırak
   da olur ama `.github` klasörünün de yüklendiğinden emin ol).
3. Depoda **Actions** sekmesine gir; "Android APK" çalışması otomatik başlar (~5–8 dk).
4. Bitince çalışmaya tıkla → en altta **Artifacts → Peridrama-debug-apk** → indir (zip içinde APK).
5. Telefona aktar, aç, "bilinmeyen kaynaklardan yüklemeye izin ver" de, kur.

Kolay paylaşım: `v0.2.0` gibi bir etiket (tag) gönderirsen APK ayrıca **Releases** sayfasına eklenir;
oradaki bağlantıyı telefonda doğrudan açabilirsin.

Test başarısız olursa çalışma kırmızı görünür ama APK yine üretilir; `kayitlar` dosyasında
`test-results.txt` ve `export-log.txt` bulunur. Bunları bana gönderirsen düzeltirim.

## Yol 2 — Kendi bilgisayarında Godot ile
1. Godot 4.3+ (standart) indir ve projeyi içe aktar.
2. **Editör → Dışa Aktarma Şablonlarını Yönet → İndir ve Yükle.**
3. JDK 17 ve Android SDK kur (en kolayı Android Studio; SDK Manager'dan "Build-Tools" ve
   "Platform-Tools" seçili olsun).
4. **Editör → Editör Ayarları → Export → Android:** "Java SDK Path" ve "Android SDK Path" alanlarını doldur.
   Hata ayıklama anahtarı (debug keystore) boşsa Godot kendisi oluşturur.
5. **Proje → Dışa Aktar → Android → Projeyi Dışa Aktar → "Hata ayıklama ile dışa aktar"** → APK.
6. Telefon USB ile bağlı ve geliştirici modu açıksa, editörün sağ üstündeki Android simgesiyle
   tek tıkla telefonda çalıştırabilirsin.

## Notlar
- Üretilen APK **debug** imzalıdır: test ve telefona yükleme için uygundur, Google Play'e yüklenemez.
  Play için ayrı bir "release keystore" gerekir (Aşama 17). Bu anahtar asla depoya konmamalı.
- Paket adı: `com.peridrama.game`, mimariler: arm64-v8a ve armeabi-v7a; en düşük Android sürümü
  Godot'nun varsayılanıdır.
- İşleyici: Compatibility (OpenGL ES 3). Çok eski cihazlarda (OpenGL ES 2) çalışmaz.
