# Karakter Simülasyonu

Ayarlanabilir tüm değerler `data/configurations/simulation.json` ve `activities.json` içindedir.

## Veri grupları (`CharacterData`)
- **Kalıcı:** id, ad, mod, doğum zamanı, yaşam süresi, görünüş
- **Gelişen:** kişilik, alışkanlıklar, ilişkiler (oyuncuyla bağ dahil), anılar, günlük
- **Anlık:** ihtiyaçlar, duygular, istekler, şu anki aktivite

## İhtiyaçlar (0..100, 100 = karşılanmış)
Açlık, uyku (enerji), temizlik, sohbet, eğlence, sağlık. Aciliyet üstel eğridir:
`urgency = ((100 - değer)/100)^2` — küçük eksikler önemsiz, büyükler çok acil.
Sohbet ihtiyacı dışa dönüklükle, eğlence merakla daha hızlı azalır.
Sağlık türetilmiştir: beden ihtiyaçlarının ortalaması 40'ın altındaysa yavaşça düşer.

## Duygular (0..1, eşzamanlı)
mutlu, huzurlu, heyecanlı, üzgün, gergin, kaygılı, yalnız, canı sıkkın.
Her duygu, ihtiyaçlardan ve kişilikten hesaplanan bir hedefe ~20 dakikalık zaman sabitiyle yaklaşır;
aktiviteler ve olaylar ani itkiler (impulse) verir.

## Kişilik (12 eksen, −1..+1)
extraversion (içe↔dışa dönük), sensitivity, patience, spontaneity, warmth, curiosity,
decisiveness, courage, orderliness, thrift, talkativeness, independence.
Oyuncunun seçtiği başlangıç eğilimi %60, rastlantı %40 etki eder.
Kişiliğin zamanla değişmesi henüz uygulanmadı.

## İstekler
Saatte ortalama 2 olasılıkla yeni istek doğar (en fazla 3 etkin, 30 dk–2 sa ömür).
Hangi isteğin doğacağı **ihtiyaçlara değil**, kişilik yakınlığına ve aktivitenin istek ağırlığına bağlıdır;
bu yüzden karakter tok olsa da atıştırmak isteyebilir.

## Karar: Utility AI
Her aktivite için skor = ihtiyaç + istek + kişilik + duygu + hafıza + alışkanlık + günün saati
− tekrar cezası. Seçim softmax ile yapılır (sıcaklık 0.28): yüksek skor daha olası ama kesin değil.
Uygun olmayan aktiviteler (örn. enerji %90 iken uyku) düşük skor alır.

## Yürütme: Behavior Tree
`Sıra( Bekle(yaklaşma 3 sn) → Uygula(etkiler zamana yayılır) → Bitir(anı, alışkanlık, istek) )`.
Yeni davranışlar yeni ağaç düğümleri olarak eklenecek.

## Oyuncu önerisi
Kabul olasılığı = lojistik( bağ·1.5 − fark·1.2 − rahatsızlık·1.5 + 0.2 ).
"Fark", önerilen aktivitenin karakterin en sevdiği seçeneğin ne kadar gerisinde olduğudur.
Reddedilmezse: kabul eder, ya da kararsız kalır, ya da erteler (öneri isteğe dönüşür, sonra kendisi yapabilir).
Her ret rahatsızlığı artırır (sabırlıda daha az); rahatsızlık saatte 0.1 azalır.

## İlişkiler
`relationships`: karşı tarafın kimliği → ilişki. Türler: `player` (yerel oyuncu), `npc`,
`remote_player` (çevrimiçi ikinci oyuncunun karakteri). Roller: friend, partner, roommate…
(birden fazla olabilir). 12 boyut (0..1): güven, sevgi, bağlılık, yakınlık, özlem, kıskançlık,
saygı, hayranlık, kırgınlık, romantik çekim, alışkanlık, rahatsızlık.
İlişki tek yönlüdür: karakter birini sevip ona güvenmeyebilir; karşı taraf kendi bakışını ayrıca tutar.
Bir karakter aynı anda birçok ilişki taşır; Birlikte Yaşam'da ikinci oyuncu ayrı ilişki olarak
eklenir, NPC ilişkileri korunur. Şu an simülasyon yalnızca oyuncu ilişkisini kullanıyor
(öneri kabulü, ısrar, uzun yoklukta özlem); NPC'ler Aşama 9'da.

## Hafıza
Anı: zaman, tür, aktivite, değer (−1..1), yoğunluk. Önem = yoğunluk · 0.5^(gün/3).
En fazla 300 anı; en önemsiz olan unutulur. Bir aktivite hakkındaki anıların ortalaması
o aktivitenin gelecekteki skorunu etkiler.

## Günlük
Uykudan sonra ya da gün değişince (en az 4 saat ara ve 3 yeni anı varsa), ayrıca oyuncu
uzun süre yokken yazılır. Yapı: duyguya göre açılış → yokluk notu → günün en belirgin 3 olayı
(olumsuzsa ek cümle) → oyuncuyla son olay → kişiliğe uygun yansıma → kapanış.
Son 8 girişte kullanılan şablonlar tekrar seçilmez.

## Çevrimdışı yaşam
Dönüşte geçen süre 30 dk'lık adımlarla (en fazla 7 gün) simüle edilir. Her adımda karakter
kendi aktivitesini seçer. İhtiyaçlar %20, sağlık %30 tabanın altına inmez. 1 günden uzun yokluk
yalnızlık ve dönüş sevinci duygusu üretir.
