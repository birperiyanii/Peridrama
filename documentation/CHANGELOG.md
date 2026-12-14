# Değişiklik Günlüğü

## 0.2.1 — 2026-12-14
- İlk gerçek derleme (GitHub Actions, Godot 4.3): **62/62 birim testi geçti**, debug APK üretildi.
- Yeni **duman testi** (`tests/smoke_test.tscn`): ana menü, yeni yaşam, oturma odası 2D/2.5D/3D,
  öneri, günlük, anılar, kaydet ve 5 saatlik çevrimdışı dönüş gerçek sahnelerle çalıştırılır;
  CI günlükte betik hatası arar.
- Geçici uygulama simgesi (`icon.svg`).
- `v` etiketli sürümlerde APK, yalnızca tüm testler geçtiyse Release sayfasına eklenir.

## 0.2.0 — 2026-12-14
- **Görünüm modları:** Otomatik / 2D / 2.5D / 3D. Menü → Görünüm ile anında geçiş, ayar kalıcı.
  2.5D ve 3D, kodla kurulan geçici bir 3D oturma odası kullanır (gece lambası, TV ışığı,
  koltukta uyuma, duyguya göre yüz).
- **İlişki modeli:** tek oyuncu bağı yerine ilişkiler koleksiyonu (12 boyut, roller, türler).
  Birlikte Yaşam kararı: ikinci oyuncu ayrı ilişki, NPC ilişkileri korunur.
- Uzun yoklukta karakterin oyuncuya özlemi bağlılığıyla orantılı artar.
- Kayıt sürümü 2; v1 kayıtlar otomatik dönüştürülür.
- **Android:** `export_presets.cfg`, ETC2/ASTC ayarı, GitHub Actions ile otomatik test + debug APK.
- Yeni testler: ilişkilerin yan yana durması, v1 geçişi, otomatik görünüm seçimi (toplam 16 grup).
- Belgeler güncellendi; yeni: BUILD_ANDROID.md.

## 0.1.0 — 2026-12-14 — Yaşam Çekirdeği (ilk sürüm)
- Godot 4 proje iskeleti, dikey ekran, klasör yapısı.
- Ana menü, kayıt yuvaları, karakter oluşturma.
- Oturma odası ekranı ve geçici karakter görseli.
- İhtiyaç, duygu, kişilik, istek, Utility AI, Behavior Tree, hafıza, günlük.
- Oyuncu önerisi ve karakterin özgür kararı.
- Çevrimdışı zaman hesabı, güvenli otomatik kayıt.
- 13 test grubu.
- Belgeler: README, AGENTS ve documentation/ altındaki 14 dosya.
