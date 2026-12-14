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

- 2026-12-14 — **Ekonomi (0.4.0):** Gümüş/Altın/Elmas 100:1, yalnızca yukarı bozdurma; kazanç: kabul
  edilen öneri, dokunma (bekleme süreli), günlük hediye, yeni evre. Değerler economy.json'da (denge testine açık).

### Paket 2 (0.5.0) — öneri olarak uygulandı, kullanıcı değiştirebilir
- 2026-12-14 — **Evcil hayvan sınırı:** Klasik Yaşam'da en fazla 2 hayvan (`pets.json` → `max_pets`).
- 2026-12-14 — **Hayvanlar ölmez (şimdilik):** ihtiyaçlar %15 tabanın altına inmez. Hayvanın kaybı ve
  Yaşam Arşivi Paket 3'te (sağlık ve ölüm) birlikte gelecek.
- 2026-12-14 — **Hayvanın bakımı ortak:** karakter (5 yaş ve üstü) aç hayvanın kabını kendi doldurur;
  oyuncunun verdiği mama ek tokluk ve güven kazandırır. Kafes/fanus hayvanları oturma odasında yaşar.
- 2026-12-14 — **Sokak hayvanı:** günde %40 olasılıkla bahçeye gelir; her gün bir kez beslenirse 3 günde
  güvenir ve sahiplenilebilir; 4 gün beslenmezse gider.
- 2026-12-14 — **Mini oyunlar:** Birlikte Oyun (Meyve Yakala, Baloncuk Patlat — karakter önce kabul etmeli),
  Günlük Oyun (Hafıza Kartları), Özel Etkinlik (Mevsim Şenliği, mevsime göre tema). 0 puan da en az ödülü
  verir; her oyunun günün ilk oynanışı +1 Altın; kaçırmanın cezası yok.
- 2026-12-14 — **Beceriler:** mini oyunlar el becerisi, refleks ve hafıza becerisini yavaşça geliştirir
  (`c.skills`, 0..1). Okul ve iş geldiğinde aynı beceriler kullanılacak.
- 2026-12-14 — **Başarımlar:** 28 rozet, 7 kategori; her biri bir kez ödül verir. Koleksiyon defteri:
  kıyafetler, dekor, lezzetler, gökyüzü (gökkuşağı dahil), dostlar.
- 2026-12-14 — **Gökkuşağı:** yağmur/fırtına dinip hava açınca 30 dakika görünür (nadir olay).

### Paket 3 (0.6.0) — öneri olarak uygulandı, kullanıcı değiştirebilir
- 2026-12-14 — **Hastalıklar öldürücü değil;** sağlık hastalıktan %15'in altına inmez. Uygulama kapalıyken yeni
  hastalık başlamaz, var olanlar iyileşmeye devam eder.
- 2026-12-14 — **Doktor:** muayene 40 Gümüş; sağlık ocağı ücretsiz (günde bir kez, daha az etkili). Para yetmese
  de bakım kilitlenmez.
- 2026-12-14 — **Doğuştan astım** karakterlerin yaklaşık %6'sında (kimlikten belirlenir, kayıtla tutarlı).
- 2026-12-14 — **Son günler:** yaşa göre artan günlük olasılık (68 yaş ~%0,4 → 80 yaş ~%22), iyi bakım ×0,6,
  kötü bakım ×1,8, kronik ×1,3. Son dönem en az 24 saat; haber görülmeden yaşam sona ermez.
  Standart 30 günlük hayatta veda genellikle 30.–35. günler arasında olur; kesin bir tarih yoktur.
- 2026-12-14 — **Anma:** "Bahçeye defnet" ya da "Müzede ölümsüzleştir"; ikisi de Yaşam Arşivi'ne yazılır.
- 2026-12-14 — **Öz değerlendirme** iki günde bir, 5 yaşından itibaren. **Kişilik kayması** günde en fazla 0,03.

## Açık kararlar (kullanıcı onayı bekliyor)
- Prototipteki 6 ihtiyaçtan "Sohbet" ve "Eğlence" ihtiyaç panelinde gösteriliyor
  (belgede panel: açlık, uyku, temizlik, sağlık + yaşa özel). Kalsın mı?
