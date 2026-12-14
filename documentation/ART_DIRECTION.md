# Sanat Yönü

## Karar (2026-12-14)
Görseller **2D, 2.5D ve 3D arasında değişebilir**. Oyuncu Menü → Görünüm'den seçer; "Otomatik"
cihazın gücüne göre seçer. Simülasyon üç görünümde de aynıdır.

| Mod | Kamera | Kime uygun | Prototipte |
|---|---|---|---|
| 2D | Önden düz çizim | Zayıf telefonlar, en az pil | Kodla çizilmiş şekiller |
| 2.5D | Sabit izometrik (ortografik), gölgesiz | Orta seviye telefonlar | Hazır 3D şekiller |
| 3D | Perspektif, hafif kamera hareketi ve karakteri takip, gölgeli | Güçlü telefonlar | Hazır 3D şekiller |

Ortak yerleşim (`RoomView.SPOTS`) sayesinde karakter üç modda da odanın aynı yerindedir.

## Ortak stil hedefi
Stilize, yumuşak formlu karakterler; sıcak ve okunaklı odalar; dikey ekran kompozisyonu.
Yaşa göre değişen görünüş, ruh hâline göre yüz ifadesi, beden dili.
Tom/Pou'nun oda tabanlı sadeliğinden esinlenilir ama görsel kimlik özgündür.
Liquid Glass benzeri arayüz öğeleri okunabilirliği bozmadan kullanılabilir.

## Üretim yaklaşımı (öneri)
1. Karakter ve eşyalar **bir kez 3D** modellenir (Blender, ücretsiz).
2. 3D ve 2.5D modları bu modelleri doğrudan kullanır (yalnızca kamera farklı).
3. 2D mod için aynı modellerden belirli açılardan **sprite** üretilir (otomatik render).
Böylece üç ayrı sanat seti çizmek gerekmez; görünüm tutarlı kalır.

## Şu anki durum
Prototipteki tüm görseller **geçicidir** ve nihai sayılmaz. Nihai stil (renk paleti, oranlar,
karakter tasarımı) onaylanmadan büyük miktarda varlık üretilmez.

## Karar gereken
- Renk paleti ve karakter oranları (çizim örnekleriyle Aşama 7 öncesi)
- Hangi ekranların kendine özgü sabit bir stili olacağı (ör. şehir haritası hep 3D, mini oyunlar hep 2D)
