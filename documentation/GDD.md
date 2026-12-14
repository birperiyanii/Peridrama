# Peridrama — Oyun Tasarım Belgesi (özet)

Ayrıntılı ve özgün tasarım: `source/` altındaki üç ana belge + `source/PERIDRAMA_DUZELTMELER.md`.
Bu dosya onların uygulanabilir özetidir; çelişkide DUZELTMELER dosyası, sonra DECISION_LOG geçerlidir.

## Kimlik
- **Ad:** Peridrama — "Bir karakterin değil, bir hayatın hikâyesi."
- **Tür:** yaşam / karakter / sosyal simülasyon
- **Platform:** Android, iOS — dikey ekran, dokunmatik
- **Felsefe:** Oyuncu etkiler. Karakter düşünür. Karakter karar verir.

## Çekirdek döngü
Karakter kendi ihtiyaç, istek, duygu ve kişiliğine göre aktivite seçer → oyuncu izler, öneride
bulunur, ilgilenir → karakter öneriyi kabul ya da reddeder, olayları hatırlar, günlüğe yazar →
oyuncu yokken de yaşam sürer → oyuncu döndüğünde neler olduğunu görür.

## Yaşam döngüsü
Bebeklik (0–2) 1 gün · Çocukluk (3–9) 4 gün · Gençlik (10–17) 9 gün · Yetişkinlik (18–59) 11 gün ·
Yaşlılık (60+) 5 gün = 30 gün. Seçenekler: 30 / 60 / 90 / özel. Yaşam süresi ölüm tarihi değildir.

## Sistemler
| Sistem | Belge | Prototipte |
|---|---|---|
| İhtiyaç, duygu, kişilik, istek, karar | CHARACTER_SIMULATION.md | Var (temel) |
| Hafıza, günlük | CHARACTER_SIMULATION.md | Var (temel) |
| Rüyalar, öz değerlendirme | — | Yok |
| Sağlık, hastalık, ölüm, Yaşam Arşivi | — | Yalnız türetilmiş sağlık |
| Sosyal ilişkiler, NPC | — | Yok |
| Aile, evlat edinme, evcil hayvan | — | Yok |
| Ev, beş yaşam alanı | UI_UX_SPECIFICATION.md | Yalnız oturma odası |
| Okul, kariyer | — | Yok |
| Ekonomi, envanter | ECONOMY.md | Yok |
| Dünya, ulaşım, mevsim, hava | — | Mevsim etiketi |
| Mini oyunlar, başarımlar, albüm | — | Yok |
| Ses ve müzik | — | Yok |
| Çok oyunculu | MULTIPLAYER.md | Yok |
| Altı mod | GAME_MODES.md | Mod alanı hazır |
