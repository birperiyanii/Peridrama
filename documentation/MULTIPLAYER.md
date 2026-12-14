# Çok Oyunculu (henüz uygulanmadı — Aşama 16)

- İsteğe bağlı; temel oyun her zaman çevrimdışı çalışır. En fazla **iki oyuncu**.
- Kullanan modlar: Ortak Ebeveynlik (4), Birlikte Yaşam (5); ziyaret, hediye ve takas diğer modlarda.
- Oyuncu kimliği: cihazda üretilen yerel profil; sunucu hesabı zorunlu değil.
- Bağlantı sırası önerisi: **yerel Wi-Fi** (Godot ENet, en kolay) → **internet** (doğrudan P2P / NAT
  geçişi; gerekirse relay) → **Bluetooth** (Godot'ta yerleşik destek yok; platforma özgü eklenti gerekir,
  Android ve iOS'ta ayrı doğrulanmalı).
- Ücretsiz ve sınırsız relay varsayılmaz; maliyet ve sınırlar seçimden önce raporlanır.
- Bütünlük: her işlemin benzersiz kimliği olur, bir kez uygulanır (eşya çoğaltma engeli);
  her oyuncu kendi karakterinin kaydının sahibidir; bağlantı kopunca son güvenli kayıt korunur,
  yeniden bağlanınca işlem kimlikleriyle eşitleme yapılır.
- Ortak çocukta (Mod 4) eşzamanlı değişiklik çakışmaları için kural belirlenecek.
