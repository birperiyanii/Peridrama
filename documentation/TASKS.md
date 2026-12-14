# Görevler

Durum: ✅ tamamlandı (kod yazıldı) · 🧪 Godot'ta doğrulanmayı bekliyor · ⬜ yapılmadı

## Aşama 1 — Proje temeli ve Yaşam Çekirdeği prototipi
| Görev | Durum |
|---|---|
| Klasör yapısı, `project.godot`, dikey ekran (720×1280, portre) | ✅ 🧪 |
| Ana menü, 3 kayıt yuvası, yeni yaşam oluşturma | ✅ 🧪 |
| Oturma odası ekranı + geçici karakter görseli, gece-gündüz | ✅ 🧪 |
| İhtiyaç sistemi (6 ihtiyaç, kişiliğe göre hız) | ✅ 🧪 |
| Duygu sistemi (8 eşzamanlı duygu) | ✅ 🧪 |
| Kişilik (12 eksen) | ✅ 🧪 |
| İhtiyaçtan bağımsız istekler | ✅ 🧪 |
| Utility AI + Behavior Tree | ✅ 🧪 |
| Oyuncu önerisi (kabul/ret/erteleme/kararsızlık, ısrar) | ✅ 🧪 |
| Hafıza + alışkanlık + anının tercihe etkisi | ✅ 🧪 |
| Günlük (yerel şablon, çeşitlilik kontrolü) | ✅ 🧪 |
| Çevrimdışı zaman hesabı + "Sen yokken" özeti | ✅ 🧪 |
| Güvenli otomatik kayıt, yedek, kurtarma | ✅ 🧪 |
| 30 günlük yaşam takvimi, 5 evre | ✅ 🧪 |
| Görünüm modları: Otomatik / 2D / 2.5D / 3D (geçici görseller) | ✅ 🧪 |
| İlişki koleksiyonu (oyuncu, NPC, ikinci oyuncu yan yana), kayıt v2 + v1 geçişi | ✅ 🧪 |
| Birim testleri (`tests/run_tests.gd`, 16 grup / 62 kontrol) | ✅ Godot 4.3'te geçti (2026-12-14) |
| Android dışa aktarma ayarı + GitHub Actions (test + debug APK) | ✅ çalışıyor |
| Duman testi: gerçek sahneler, 2D/2.5D/3D, çevrimdışı dönüş | ✅ CI'da |
| Uygulama simgesi (geçici) | ✅ |
| Tom/Pou tarzı arayüz: giriş, mod seçimi, oluşturma, ana ekran, 5 oda, günlük, albüm, ayarlar, sen yokken | ✅ (ekran görüntüleriyle doğrulandı) |
| Mod 1 Klasik Yaşam | ✅ oynanabilir |
| Mod 2 Hayalimdeki Çocuk (doğum / evlat edinme) | ✅ oynanabilir |
| Mod 3 Zamansız Yaşam (başlangıç yaşı, durdurma, süre değiştirme) | ✅ oynanabilir |
| Ekonomi: Gümüş/Altın/Elmas, ödüller, bozdurma (0.4.0) | ✅ |
| Telefon: market, giyim, mobilya, cüzdan, takvim (0.4.0) | ✅ |
| Envanter, gardırop (saç, tişört, desen, aksesuar), dekorasyon (0.4.0) | ✅ |
| Hava durumu + mevsim etkisi, takvim (0.4.0) | ✅ |
| Yaşa uygun etkinlik ve görünüş (bebek tulumu, yaşlı hırkası) (0.4.0) | ✅ |
| Evcil hayvanlar: 6 tür, bakım, bağ, barınak, sokak hayvanı (0.5.0) | ✅ |
| Mini oyunlar: 4 oyun, 3 kategori, beceriler (0.5.0) | ✅ |
| Başarımlar (28) ve koleksiyon defteri, nadir olaylar (0.5.0) | ✅ |
| Sağlık: 8 durum, doktor, eczane, diş fırçalama, hasta görünüşü (0.6.0) | ✅ |
| Rüyalar (7 tür), öz değerlendirme, kişilik değişimi (0.6.0) | ✅ |
| Yaşlılık, son günler, veda, Yaşam Arşivi; hayvanların vedası (0.6.0) | ✅ |
| Mod 4 Ortak Ebeveynlik | 🔒 çok oyunculu altyapı gerekiyor (Aşama 16) |
| Mod 5 Birlikte Yaşam | 🔒 NPC sistemi gerekiyor (sıradaki: Aşama 9) |
| Mod 6 Keşif ve Yaşam Dünyası | 🔒 şehir, aile, ev sistemleri gerekiyor |
| APK'yı gerçek telefonda denemek (2D / 2.5D / 3D akıcılık) | ⬜ |

## Prototipte bilinçli olarak eksik
- Rüyalar, öz değerlendirme ayrı sistem olarak yok (günlükte basit yansıma cümleleri var).
- Yüz ifadesi yalnızca ağız ve baş eğimi; iskelet animasyonu yok.
- NPC yok; ilişki altyapısı hazır ama NPC'ler Aşama 9'da gelecek.
- Okul/iş, NPC ve sosyal hayat, ses, öğretici henüz yok (Paket 4–5).
- Yaşa göre karakter görünüşü yalnızca boy ve saç rengi (yaşlılık) ile değişiyor.

## Sonraki aşamalar
2–6 (veri, simülasyon, karar, hafıza, zaman/kayıt) prototipte temel düzeyde var; derinleştirilecek.
7 Görsel yaşam alanları · 8 Sağlık ve yaşam döngüsü · 9 Sosyal yaşam/NPC · 10 Aile ve evcil hayvan ·
11 Okul ve kariyer · 12 Ekonomi ve ev · 13 Dünya · 14 Mini oyunlar · 15 Altı mod ·
16 Çok oyunculu · 17 Test ve optimizasyon. Ayrıntı: `DEVELOPMENT_ROADMAP.md`.
