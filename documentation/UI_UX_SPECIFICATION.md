# Arayüz Şartnamesi

## Ana ekran (hedef)
- **Üst:** saat, tarih, mevsim, hava, karakterin kısa durumu
- **İhtiyaç paneli:** açlık, uyku, temizlik, sağlık + yaşa özel ihtiyaçlar
- **Merkez:** karakter ve aktif oda; dokunma ve sürükleme
- **Hızlı erişim:** gardırop, envanter, albüm, telefon, ayarlar
- **Alt navigasyon (kesin):** oturma odası, mutfak, yatak odası, banyo, bahçe
- Okul ve iş alt navigasyonda olmaz; telefon/bilgisayar/mekân üzerinden açılır.

## Prototipte olan
- Üst satır: saat, tarih, mevsim, yaşam evresi, yaş; ikinci satır baskın duygu
- 6 ihtiyaç çubuğu (2 sütun)
- Oturma odası çizimi (pencere gece-gündüze göre renk değiştirir, gece karartması)
- Karakter, aktiviteye göre odada yer değiştirir; ağız ifadesi duyguya göre değişir
- Alt düğmeler: **Öner**, **Günlük**, **Anılar**, **Menü** (kaydet, test hızı,
  görünüm: Otomatik / 2D / 2.5D / 3D, ana menü)
- Görünüm modu anında değişir ve `user://settings.cfg` içinde saklanır.
- Hava durumu ve hızlı erişim henüz yok, bu yüzden ekranda gösterilmiyor.

## Kurallar
- Görünen her buton gerçek işlev taşır.
- Dokunma alanı en az 96 px (720 px genişlikte ≈ 12 mm).
- Yazı boyutu en az 22 px.
- Erişilebilirlik (ses, kontrast, animasyon yoğunluğu) Aşama 7'de ayarlara eklenecek.
