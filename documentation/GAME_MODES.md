# Oyun Modları

Altı mod aynı simülasyon çekirdeğini kullanır. Mod; başlangıç koşulunu, açık özellikleri ve
kapsamı belirler. `CharacterData.mode` alanı şimdiden kayıtta tutulur (şu an hep `classic`).

| # | Mod | Özet | Durum |
|---|---|---|---|
| 1 | Klasik Yaşam | Tek karakter, sabit ev, 5 alan, evlat edinme ve evcil hayvan var; ev alma/kiralama/taşınma, geniş aile yok | Prototip bu modun çekirdeği |
| 2 | Hayalimdeki Çocuk | Biyolojik ya da evlat edinilmiş çocuk; görünüş, genetik, başlangıç mizacı | ⬜ |
| 3 | Zamansız Yaşam | Başlangıç yaşı, yaşlanmayı durdurma, süreyi oyun içinde değiştirme; geçmiş korunur | ⬜ (`life_total_days` hazır) |
| 4 | Ortak Ebeveynlik | 2 oyuncu, ortak çocuk, yerel oyuncu profilleri, eşzamanlı olmak zorunlu değil | ⬜ |
| 5 | Birlikte Yaşam | Aşağıya bak | ⬜ |
| 6 | Keşif ve Yaşam Dünyası | Geniş aile, soy ağacı, ev alma/kiralama/taşınma, şehir, araç, işletme | ⬜ |

Evlat edinme: 1, 2, 4, 6. Yaşam süresi oyun içinde yalnızca 3. modda değişir.

## Mod 5 — Birlikte Yaşam (güncel tanım, 2026-12-14)
**Çevrimdışı:** Oyuncu NPC karakterlerle tanışır; arkadaşlık ve romantik ilişki geliştirebilir;
birlikte yaşayabilir, ortak aktiviteler yapabilir; ilişkiler oyuncu oyunda değilken de gelişir;
internet gerekmez.

**Çevrimiçi:** İkinci oyuncu kendi karakteriyle katılır; birlikte yaşama, aktiviteler, ziyaret,
ilişki geliştirme; en fazla iki oyuncu; bağlantı kesilince karakter kayıtları korunur.

**Teknik:** NPC ve oyuncu ilişkileri aynı `Relationship` altyapısını kullanır. Çevrimiçi oyuncu
modu oynamanın şartı değildir.

**Karar (2026-12-14):** İkinci oyuncu **ayrı bir ilişki** olarak eklenir. NPC ilişkileri (partner
dahil) korunur; ikinci oyuncu NPC'nin yerini almaz. NPC bu duruma kendi kişiliğine göre tepki verir
(kıskançlık, uzaklaşma, kabullenme). Veri yapısı hazır: karakterin `relationships` koleksiyonunda
`npc` ve `remote_player` türleri yan yana durur (test: `t_relationships_coexist`).
