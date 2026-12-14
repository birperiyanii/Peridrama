# Peridrama – Belge Düzeltmeleri (Errata)

Kapsam: "Peridrama Master Ana Proje Promptu", "Peridiano Life Master Geliştirme Promptu" ve "PeridramaLife Master Ana Proje Promptu" belgeleri.
Geçerli kaynak: Bu dosya üç belgeyle çelişirse bu dosya geçerlidir.

---

## 1. Kesin oyun adı

**Karar:** Oyunun kesin adı **Peridrama**'dır.

| Eski | Yeni |
|---|---|
| Peridiano Life, Peridiano | Peridrama |
| PeridramaLife, PERİDRAMALIFE | Peridrama |
| Proje klasörü `PeridianoLife/` | `Peridrama/` |
| "Proje adı geliştirme sürecinde geçici olarak kullanılabilir. Nihai marka adı ayrıca belirlenebilir." | "Proje adı Peridrama'dır ve kesindir." |
| "Bu proje için... Peridiano Life'ın temel deneyimini hiçbir zaman kaybetme" | "Peridrama'nın temel deneyimini hiçbir zaman kaybetme" |

Godot proje adı, paket kimliği (örn. `com.peridrama.game`), uygulama adı ve belge başlıkları buna göre ayarlanır.

---

## 2. Birlikte Yaşam (Mod 5) – güncel tanım

Üç belgedeki Mod 5 / 4.5 bölümlerinin yerine geçer.

**Çevrimdışı:**
- Oyuncu NPC karakterlerle (birden fazla) tanışır.
- Arkadaşlık ve romantik ilişki geliştirebilir.
- Birlikte yaşayabilir, ortak aktiviteler yapabilir.
- İlişkiler oyuncu oyunda değilken de gelişir.
- İnternet gerekmez.

**Çevrimiçi:**
- İkinci oyuncu kendi karakteriyle dünyaya katılır.
- İki oyuncu birlikte yaşayabilir, aktivite yapabilir, birbirini ziyaret edebilir, ilişkilerini geliştirebilir.
- En fazla iki oyuncu.
- Bağlantı kesilince karakter kayıtları korunur.

**Teknik kural:** NPC ilişkileri ve oyuncu ilişkileri aynı `Relationship` altyapısını kullanır. Çevrimiçi oyuncunun varlığı modu oynamanın şartı değildir.

**Karar (kullanıcı, 2026-12-14):** İkinci oyuncu ayrı bir ilişki olarak eklenir; NPC ilişkileri (partner dahil) korunur, hiçbiri diğerinin yerini almaz.

---

## 3. Düzeltilen hatalar

| # | Konum | Sorun | Düzeltme |
|---|---|---|---|
| 1 | Belge 2, §17 son cümle | "Gerçekle parayla zorunlu satın alma veya ücretli avantaj oluşturma." Yazım hatası ve yasak olduğu belirsiz | "Gerçek parayla zorunlu satın alma veya ücretli avantaj **oluşturma; bu yasaktır**." |
| 2 | Belge 1, §6.3 Kişilik | "Dışa dönüklük" ve "İçe dönüklük" gibi zıt uçlar ayrı boyut olarak sayılmış | Boyutlar eksen olarak tanımlanır (Belge 3 §5 listesi esas alınır): dışa/içe dönüklük, hassasiyet/soğukkanlılık, sabır/acelecilik, spontanelik/temkinlilik, sevecenlik/mesafelilik, merak/analitiklik, kararlılık/kararsızlık, cesaret/tedbirlilik, düzenlilik/dağınıklık, tutumluluk/savurganlık, konuşkanlık/sessizlik, bağımsızlık/bağlılık. Her biri −1..+1 ölçeğinde |
| 3 | Belge 2 §7 ve Belge 1 §6.3 | İki farklı kişilik listesi | Madde 2'deki liste tek geçerli listedir |
| 4 | Belge 2 Mod 4, Belge 3 Mod 4 | "Hesap" ifadesi zorunlu bulut hesabı çağrıştırıyor, "ücretli/zorunlu sunucu yok" ilkesiyle çelişiyor | "Hesap" yerine **yerel oyuncu profili** (cihazda üretilen benzersiz ID). Sunucu hesabı zorunlu değildir |
| 5 | Belge 2 §25 | `documentation/` klasörü iki kez listelenmiş; `saves/` proje içinde | Tek `documentation/`. Kayıtlar projede değil `user://` altında tutulur; `saves/` depoya eklenmez (.gitignore) |
| 6 | Belge 1 §37 / Belge 2 §31 | İki farklı belge listesi | Birleşik liste: README, AGENTS, GDD, TECHNICAL_ARCHITECTURE, ART_DIRECTION, CHARACTER_SIMULATION, GAME_MODES, UI_UX_SPECIFICATION, ECONOMY, SAVE_SYSTEM, MULTIPLAYER, DEVELOPMENT_ROADMAP, TEST_PLAN, DECISION_LOG, CHANGELOG, TASKS (.md) |
| 7 | Belge 1 §28, Belge 2 §4, Belge 3 §22 | Veri tabanı ve motor ifadeleri farklı (SQLite hedef / SQLite değerlendirilir / motor doğrulanmadan kesin değil) | Tek ifade: **Godot 4.x + GDScript varsayılandır; çalışma ortamında doğrulanır.** İlk prototipte sürümlenmiş JSON depolama adaptörü kullanılır; veri katmanı SQLite'a geçişe uygun tasarlanır. Uygun, lisansı doğrulanmış, bakımı süren bir eklenti bulunmadan SQLite bağımlılığı eklenmez |
| 8 | Belge 1 §30, Belge 2 §24, Belge 3 §21 | Sanat yönü: "stilize 3D + sabit kamera" / "2.5D değerlendirilebilir" / "kendine özgü" | **Karar (kullanıcı, 2026-12-14):** görseller 2D, 2.5D ve 3D arasında değişebilir (oyuncu seçer, "Otomatik" cihaza göre seçer). Bkz. ART_DIRECTION.md. Nihai sanat stili onaylanmadan büyük ölçekte varlık üretilmez |
| 9 | Belge 2 başlık ve §30 | "OPENCode" / "OpenCode" yazımı karışık | **OpenCode** |
| 10 | Belge 1 başlığı | Başlıkta "PERİDRAMALIFE", içerikte "Peridiano Life" | Her yerde "Peridrama" |
| 11 | Belge 3 §25 madde 18–19 | "Çevrimdışıda NPC, çevrimiçinde ikinci oyuncu" tek NPC varmış gibi | Madde 2'deki güncel tanım. NPC'ler çoğul |
| 12 | Belge 3 §25 | "Henüz kesinleşmemiş teknik kararlar karıştırılmamalı" ilkesi (madde 30) ile Godot/SQLite ifadeleri çelişiyor | Madde 7 çözer: motor ve veri tabanı teknik karardır, değiştirilmez tasarım ilkesi değildir |

---

## 4. Kontrol edilip tutarlı bulunanlar (değişiklik yok)

- Yaşam evreleri 1+4+9+11+5 = 30 gün; yaş aralıkları (0–2, 3–9, 10–17, 18–59, 60+) tutarlı.
- Evlat edinme modları: 1, 2, 4, 6.
- Geniş aile, ev alma/kiralama/taşınma: yalnızca Mod 6.
- Beş alt navigasyon alanı, üç para birimi, 100:1 dönüşüm (test sonrası ayarlanır).
- Oyuncu ve karakter ekonomisi ayrı; Elmas gerçek parayla satılmaz.
- Çok oyunculu en fazla iki oyuncu; relay ücretsiz varsayılmaz.

---

## 5. Karar günlüğü girdileri (DECISION_LOG.md için)

- 2026-12-14: Oyun adı Peridrama olarak kesinleşti.
- 2026-12-14: Birlikte Yaşam tasarımı güncellendi (Bölüm 2).
- 2026-12-14: Kişilik modeli eksen tabanlı hale getirildi.
- 2026-12-14: Sunucu hesabı yerine yerel oyuncu profili esas alındı.
