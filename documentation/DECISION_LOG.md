# Karar Günlüğü

Biçim: tarih — karar — gerekçe — durum.

## Onaylanmış tasarım kararları (kullanıcı)
- 2026-12-14 — Oyunun kesin adı **Peridrama**. — Kullanıcı kararı. — Onaylı.
- 2026-12-14 — Birlikte Yaşam güncel tanımı: çevrimdışında birden fazla NPC ile tanışma,
  arkadaşlık/romantik ilişki, birlikte yaşama, ilişkiler oyuncu yokken de gelişir; çevrimiçinde
  ikinci oyuncu kendi karakteriyle katılır; en fazla 2 oyuncu; bağlantı kopunca kayıtlar korunur.
  — Kullanıcı kararı. — Onaylı.
- 2026-12-14 — **İkinci oyuncu ayrı bir ilişki olarak eklenir.** Mevcut NPC ilişkileri (partner dahil)
  korunur, hiçbiri diğerinin yerini almaz. NPC bu duruma kendi kişiliğine göre tepki verir
  (ör. kıskançlık, uzaklaşma ya da kabullenme); oyuncu bunu zorla belirleyemez.
  — Kullanıcı kararı. — Onaylı. Uygulama: `scripts/social/relationship.gd`, kayıt sürümü 2.
- 2026-12-14 — **Görseller 2D, 2.5D ve 3D arasında değişebilir.** — Kullanıcı kararı. — Onaylı.
  Uygulanan yorum: oyuncu Menü → Görünüm'den Otomatik / 2D / 2.5D / 3D seçer; "Otomatik" cihaza
  göre seçer. Mimari, ileride her ekranın (oda, şehir, mini oyun) kendi stilini seçmesine de izin verir.
  Kullanıcı farklı bir anlam kastettiyse bu madde güncellenecek.
- Üç ana belgede ortak olan tüm "değiştirilemez ilkeler" (bkz. AGENTS.md). — Onaylı.

- 2026-12-14 — **Arayüz Tom/Pou tarzında olacak** (kullanıcı: "Tom veya Pou tarzı bir oyun istiyordum",
  "arayüzü baştan sona yeniden tasarla"). — Onaylı. Uygulandı (0.3.0).
- 2026-12-14 — **Her değişiklikte uygulamanın görünümü kullanıcıya gönderilir** (kullanıcı isteği). —
  Onaylı. CI her derlemede gerçek ekran görüntüleri alır.

## Belge düzeltmeleri (kullanıcı "hataları sen düzelt" dedi)
- 2026-12-14 — Kişilik, zıt uçları olan 12 eksen olarak modellenir (−1..+1).
- 2026-12-14 — Ortak Ebeveynlik'te "hesap" yerine yerel oyuncu profili; sunucu hesabı zorunlu değil.
- 2026-12-14 — Kayıtlar `user://` altında tutulur, proje klasöründe `saves/` yok.
- 2026-12-14 — Tek belge listesi kullanılır (README, AGENTS + documentation/ altındakiler).
- Ayrıntı: `source/PERIDRAMA_DUZELTMELER.md`.

## Teknik kararlar (değiştirilebilir, gerekçeli)
- 2026-12-14 — **Godot 4.3+ / GDScript** varsayılan. Bu oturumda Godot kurulu değildi;
  sürüm GitHub Actions'ta (4.3-stable) ve kullanıcının bilgisayarında doğrulanacak.
- 2026-12-14 — İşleyici **Compatibility (OpenGL ES 3)**: düşük donanımlı telefonlarda en geniş destek;
  2.5D/3D görünümler de bu işleyicide çalışır.
- 2026-12-14 — İlk prototipte **sürümlü JSON kayıt** (sağlama toplamı + geçici dosya + yedek).
  SQLite, lisansı ve bakımı doğrulanmış bir eklenti bulunana kadar eklenmez.
- 2026-12-14 — **Görünüm katmanı:** ortak `RoomView` arayüzü; `RoomView2D` (çizim),
  `RoomView3D` iki kamerayla: "2.5d" = sabit ortografik/izometrik, gölgesiz; "3d" = perspektif,
  hafif kamera hareketi, gölgeli. 2.5D ve 3D aynı 3D sahneyi paylaşır.
- 2026-12-14 — **Otomatik görünüm seçimi:** masaüstü → 3D; telefon: bellek < 3 GB → 2D,
  < 6 GB → 2.5D, üstü → 3D; bellek bilinmiyorsa 2.5D. Eşikler `graphics.json`'da. Gerçek cihaz
  ölçümleriyle ayarlanacak.
- 2026-12-14 — **Sanat üretimi önerisi:** karakter ve eşyalar bir kez 3D modellenir (Blender, ücretsiz);
  aynı modeller 3D ve 2.5D'de doğrudan, 2D'de bu modellerden üretilmiş sprite'lar olarak kullanılır.
  Böylece üç ayrı sanat seti çizilmez. (Öneri; sanat aşamasında kesinleşecek.)
- 2026-12-14 — Utility AI seçimi en yüksek skoru değil, sıcaklık kontrollü olasılıksal seçimi
  kullanır (`temperature`); karakterin her zaman en verimli davranışı seçmemesi için.
- 2026-12-14 — Çevrimdışı hesap 30 dakikalık adımlarla, en fazla 7 gün ayrıntılı yapılır;
  ihtiyaçlar %20, sağlık %30 tabanın altına inmez (yokluk ağır cezalandırılmaz).
- 2026-12-14 — Simülasyon "Test hızı" yalnızca ihtiyaç/aktivite hızını değiştirir; saat, tarih ve
  yaş her zaman gerçek zamanla ilerler (üç zaman kavramı ayrı).
- 2026-12-14 — Sağlık şimdilik türetilmiş bir ihtiyaç (beden ihtiyaçları uzun süre kötüyse düşer).
  Hastalık sistemi Aşama 8'de ayrı modül olarak eklenecek.
- 2026-12-14 — **APK üretimi:** GitHub Actions (ücretsiz) ile debug APK; release imzası Aşama 17'de.
  İmza anahtarları depoya konmaz.

- 2026-12-14 — **Otomatik görünüm = 2D çizgi görünüm** (Tom/Pou tarzı) her cihazda. 2.5D/3D ayarlardan
  seçilebilir ama deneyseldir ve yalnızca oturma odasında vardır (3D sanat yok). Eşikler graphics.json'da.
- 2026-12-14 — **Karakterin odası:** bir işle meşgulken o işin odasındadır (yemek → mutfak, uyku → yatak
  odası...). Boştayken oyuncunun açtığı odaya gelir. Başka odadayken "Yanına git" kartı çıkar.
- 2026-12-14 — **Eşyalar öneridir:** dokunmak ya da sürükleyip bırakmak öneri verir; karakter kabul,
  ret, erteleme ya da kararsızlıkla cevap verir (özgür irade korunur).
- 2026-12-14 — **Evlat edinilen çocuk** 5 yaşında gelir; oyuncuya güveni düşük başlar.
- 2026-12-14 — **Kilitli modlar** (4, 5, 6) menüde görünür ama açılmaz; dokununca neden kapalı olduğu yazar.

## Açık kararlar (kullanıcı onayı bekliyor)
- Prototipteki 6 ihtiyaçtan "Sohbet" ve "Eğlence" ihtiyaç panelinde gösteriliyor
  (belgede panel: açlık, uyku, temizlik, sağlık + yaşa özel). Kalsın mı?
