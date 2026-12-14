# Kayıt Sistemi

- Konum: `user://saves/slot_N.json` (N = 1..3). Proje klasörüne kayıt yazılmaz.
- Ayarlar ayrı dosyada: `user://settings.cfg` (görünüm modu vb.). Yaşam kaydından bağımsızdır.
- Biçim: `{version, saved_at, checksum (SHA-256), payload (karakter JSON metni)}`.
- Yazma: `.tmp` dosyasına yaz → oku ve sağlama toplamını doğrula → geçerli eski ana kayıt `.bak` olur
  → `.tmp` ana kayıt olur. Okunamayan eski ana kayıt silinmez, `.corrupt_<zaman>` olarak saklanır.
- Okuma sırası: geçerli `.tmp` → ana → `.bak`. Biri bozuksa sıradaki denenir.
- Ne zaman: yeni yaşamda, 30 saniyede bir, menüden "Kaydet", uygulama arka plana alınınca/kapanırken.
- Dolu bir yuvaya yeni yaşam başlatılamaz. Yuva silme özelliği henüz yok.

## Sürümler
| Sürüm | Değişiklik | Geçiş |
|---|---|---|
| 1 | İlk sürüm; oyuncu bağı tek `player_bond` sözlüğü | — |
| 2 | `relationships` koleksiyonu (oyuncu, NPC, ikinci oyuncu ilişkileri) | v1 `player_bond` otomatik olarak oyuncu ilişkisine dönüştürülür (test: `t_v1_save_migration`) |
| 3 | `mode_options`, `aging_paused`, `paused_since`, `paused_total` (modlar) | Eksik alanlar varsayılanla dolar |
| 4 | `player_wallet`, `money`, `inventory`, `wardrobe`, `decor`, `last_gift_day`, `last_stage`; görünüşte `hair_style`, `shirt`, `pattern`, `accessory` | Başlangıç parası, eşyaları ve tişörtü eklenir (test: `t_v3_migration_economy`) |
| 5 | `pets`, `stray`, `stats`, `achievements`, `collection`, `minigames`, `skills` | Boş başlar, mevcut veri korunur (test: `t_v4_migration_progress`) |
| 6 | `health_state`, `dreams`, `personality_log`, `life_end`, `pet_memorial` | Boş başlar; doğuştan yatkınlık kimlikten atanır (test: `t_medicine_flow`) |

Daha yeni sürümlü bir kayıt eski oyunla yüklenmez; dosya korunur. Eksik alanlar yüklemede
varsayılanla tamamlanır.

Planlanan: SQLite adaptörü (doğrulanmış eklenti bulunursa), isteğe bağlı bulut yedek.


## Yaşam Arşivi
- Sona eren her hayat `user://archive/<karakter kimliği>.json` dosyasına yazılır (geçici dosya + yer değiştirme).
- Aynı kimlik ikinci kez yazılırsa eski dosya korunur, yenisi zaman damgalı adla saklanır.
- Kayıt yuvası boşaltılırken dosyalar silinmez: `slot_N.json.retired_<zaman>` adıyla kenara alınır.
