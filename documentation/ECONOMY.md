# Ekonomi

## Uygulanan (0.4.0)
- Para birimleri: **Gümüş, Altın, Elmas** — üçü de oyun içinde kazanılır. Elmas gerçek parayla satılmaz.
- Oran: 100 Gümüş = 1 Altın, 100 Altın = 1 Elmas (`data/configurations/economy.json`, denge testine açık).
  Cüzdanda yalnızca yukarı doğru bozdurma var.
- Başlangıç: 300 Gümüş, 3 Altın, 0 Elmas; elma ×3, kurabiye ×2, süt ×1; mercan tişört.
- **Kazanç:** kabul edilen öneri +4 Gümüş; karaktere dokunma +1 Gümüş (45 sn bekleme);
  günlük hediye +50 Gümüş +1 Altın (günde bir, ilk girişte); yeni yaşam evresi +5 Altın +1 Elmas.
- **Mağazalar (telefon):** Market (yiyecek), Giyim (tişört, desen, aksesuar), Mobilya (dekor).
  Kıyafet bir kez alınır; yiyecek ve dekor adetlidir.
- **Oyuncu bakiyesi** (`player_wallet`) ile **karakter bakiyesi** (`money`, şimdilik kullanılmıyor;
  maaş/harcama Aşama 11–12) ayrıdır.
- Zorunlu satın alma, ücretli avantaj ve zorunlu reklam yok. Para bitince temel yaşam kilitlenmez:
  karakter acıkınca kendi atıştırmasını yine yapar; yalnızca oyuncunun vereceği yiyecek azalır.

## Planlanan
- Karakter ekonomisi: maaş, harç, fatura, birikim, borç (okul ve iş ile).
- Üretim (bahçeden sebze, yemek pişirme), satış; hatıra eşyaları satılamaz/silinemez.
- 6. mod: gelişmiş ekonomi, mülk, kira, işletme.
