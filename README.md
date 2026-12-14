# Peridrama

> Bir hayatı yönetmiyorsun. Bir hayatın büyümesine tanıklık ediyorsun.

Android ve iOS için, dikey ekranlı, çevrimdışı çalışan yaşam simülasyonu.
Motor: **Godot 4.3+**, dil: **GDScript**. Ücretli API, sunucu veya eklenti yok.

## Şu anki durum: 0.3.0 — Tom/Pou tarzı arayüz, 5 oda, 3 oynanabilir mod

Kodu yazılmış sistemler:

- Ana menü, 3 kayıt yuvası, yeni yaşam oluşturma (ad, saç, ten, 3 kişilik eğilimi)
- Tom/Pou tarzı çizgi arayüz: büyük karakter, yuvarlak ihtiyaç göstergeleri, 5 oda (oturma odası, mutfak,
  yatak odası, banyo, bahçe), eşyalarla öneri (dokun / sürükle-bırak), dokunma tepkileri, konuşma balonları
- Günlük (defter), Anılar (albüm), Ayarlar, "Sen yokken" kartı
- 6 modlu seçim: Klasik Yaşam, Hayalimdeki Çocuk, Zamansız Yaşam oynanabilir; 4–6 kilitli (nedeni yazıyor)
- Görünüm: 2D varsayılan; 2.5D / 3D deneysel (yalnızca oturma odası)
- 6 ihtiyaç (açlık, uyku, temizlik, sohbet, eğlence, sağlık), 8 eşzamanlı duygu, 12 kişilik ekseni
- İhtiyaçlardan bağımsız istekler
- Utility AI (karakter kendi aktivitesini seçer) + Behavior Tree (seçilen aktiviteyi yürütür)
- Oyuncu önerisi: karakter kabul eder, reddeder, erteler ya da kararsız kalır; ısrar rahatsızlık yaratır
- Hafıza (önemi zamanla azalan anılar), anıların gelecekteki tercihleri etkilemesi, alışkanlıklar
- Yerel şablonlarla günlük (oyuncu okur, değiştiremez)
- İlişki altyapısı: oyuncu, NPC ve çevrimiçi ikinci oyuncu ilişkileri yan yana (12 boyut)
- Çevrimdışı zaman hesabı (oyun kapalıyken geçen süre; ağır ceza yok) ve "Sen yokken" özeti
- Güvenli otomatik kayıt (geçici dosya → doğrulama → değiştirme, yedek, bozuk kayıttan kurtarma)
- Gece-gündüz (gerçek yerel saatten), 30 günlük yaşam takvimi ve 5 yaşam evresi
- Android dışa aktarma ayarı ve GitHub ile otomatik APK üretimi

Henüz **olmayanlar**: NPC'ler (Birlikte Yaşam), çok oyunculu (Ortak Ebeveynlik), şehir/aile/ev (Keşif modu),
ses, hastalık, okul/iş, ekonomi, evcil hayvan, mini oyunlar. Bkz. `documentation/TASKS.md`.

## APK (Android)

Ayrıntı: **`documentation/BUILD_ANDROID.md`**. Kısaca:
- **GitHub ile:** projeyi bir GitHub deposuna yükle → Actions sekmesi testleri çalıştırır ve
  `Peridrama-debug.apk` üretir → Artifacts'tan indir, telefona kur.
- **Kendi bilgisayarında:** Godot → Dışa aktarma şablonları + Android SDK → Proje → Dışa Aktar → Android.

## Bilgisayarda çalıştırma

1. [Godot 4.3 veya üstü](https://godotengine.org) indir (standart sürüm, .NET gerekmez).
2. Godot'ta **İçe Aktar** → bu klasördeki `project.godot`.
3. **F5** ile çalıştır. Pencere dikey telefon oranında açılır.
4. Ayarlar → *Test hızı* ile ihtiyaç ve aktiviteleri x60 / x600 hızlandırabilirsin (saat ve yaş gerçek zamanla ilerler).
5. Ayarlar → *Görünüm* ile 2D / 2.5D / 3D arasında geçebilirsin.

Yazı tipi (Nunito, SIL OFL) CI'da indirilir; yerelde `assets/fonts/Nunito.ttf` yoksa varsayılan yazı tipi kullanılır.

## Testler

```bash
godot --headless --path . --import          # ilk seferde sınıf önbelleği için
godot --headless --path . -s tests/run_tests.gd
```

Çıkış kodu 0 ise tüm testler geçmiştir. GitHub'a yüklendiğinde otomatik çalışır.

> **Önemli:** Bu sürüm Godot bulunmayan bir ortamda yazıldı. Kod gözden geçirildi ama
> henüz Godot'ta derlenmedi ve testler çalıştırılmadı. İlk derlemede çıkan hataları bildir.

## Klasörler

```
scripts/core         oyun durumu, yapılandırma, ayarlar
scripts/character    karakter verisi, yaşam takvimi
scripts/simulation   ihtiyaç, duygu, istek, aktivite, simülasyon motoru
scripts/ai           Utility AI ve Behavior Tree
scripts/memory       hafıza ve günlük
scripts/social       ilişkiler
scripts/save         kayıt sistemi
scripts/ui           ekranlar; ui/views altında 2D / 2.5D / 3D görünümler
data/configurations  tüm ayarlanabilir değerler (JSON)
documentation/       tasarım ve teknik belgeler; source/ altında özgün belgeler
tests/               testler
.github/workflows/   otomatik test ve APK üretimi
```
