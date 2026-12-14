# Test Planı

## Otomatik birim testleri — `tests/run_tests.gd`
```
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
```
GitHub Actions bu testleri her yüklemede otomatik çalıştırır (`.github/workflows/android.yml`).

| Test | Doğrular |
|---|---|
| t_config | JSON yapılandırmalar yükleniyor |
| t_life_stages | 30/60 günlük takvimde evreler doğru; yaş üst sınırda sabit, otomatik ölüm yok |
| t_needs | İhtiyaçlar azalıyor; çevrimdışında tabanın altına inmiyor |
| t_emotions | Aynı anda birden fazla belirgin duygu |
| t_desires_independent | Tüm ihtiyaçlar doluyken de istek doğuyor |
| t_personality_differs | Dışa dönük karakter içe dönükten daha sık sohbet seçiyor |
| t_suggestion_can_be_refused | Öneri reddedilebiliyor ve kabul edilebiliyor; bağ kabulü artırıyor |
| t_memory_preference | Olumlu/olumsuz anılar tercihi değiştiriyor |
| t_save_roundtrip_and_recovery | Kayıt-yükleme; bozuk ana kayıt yedekten kurtarılıyor |
| t_catch_up | 10 saatlik yokluk hesaplanıyor, anı ve günlük üretiliyor |
| t_long_absence_not_fatal | 60 günlük yokluk karakteri öldürmüyor |
| t_journal_variety | Günlük girişleri boş değil ve çeşitli |
| t_sim_runs_without_player | Oyuncu komutu olmadan karakter aktiviteleri tamamlıyor |
| t_relationships_coexist | Oyuncu, NPC ve ikinci oyuncu ilişkileri yan yana; NPC ilişkisi korunuyor; kayıttan dönüyor |
| t_v1_save_migration | Eski (v1) kayıt yeni ilişki yapısına kayıpsız geçiyor |
| t_view_mode_resolution | Otomatik görünüm seçimi cihaz belleğine göre doğru |

**Durum (2026-12-14):** GitHub Actions'ta Godot 4.3-stable ile **62/62 kontrol geçti**.

## Duman testi — `tests/smoke_test.tscn`
```
godot --headless --path . res://tests/smoke_test.tscn
```
Gerçek sahneleri çalıştırır: ana menü → yeni yaşam → oturma odası (2D, 2.5D, 3D, Otomatik) →
öneri, günlük, anılar, kaydet, test hızı → 5 saatlik çevrimdışı dönüş ve "Sen yokken" penceresi.
Ayrı kayıt klasörü kullanır. CI günlükte `SCRIPT ERROR` / `Parse Error` arar; sonunda `SMOKE OK` bekler.
Başsız modda görüntü çizilmediği için görsel doğruluğu değil, betiklerin hatasız çalıştığını doğrular.

## Elle kontrol listesi (Godot'ta / telefonda)
- [ ] Proje hata vermeden açılıyor, ana menü görünüyor
- [ ] Yeni yaşam oluşturulup oturma odasına geçiliyor
- [ ] Karakter kendi başına aktivite değiştiriyor (Test hızı x60 ile)
- [ ] Öneri verince farklı cevaplar alınabiliyor
- [ ] Menü → Görünüm: 2D, 2.5D, 3D arasında geçiş çalışıyor; karakter her modda doğru yerde
- [ ] 3D modda gece lamba yanıyor, TV açıkken ekran parlıyor, uyurken karakter koltukta yatıyor
- [ ] Uygulamayı kapatıp 3+ dakika sonra açınca "Sen yokken" penceresi çıkıyor
- [ ] Günlük ve Anılar panelleri doluyor
- [ ] APK telefona kuruluyor; dikey ekranda yazılar okunuyor, düğmeler dokunulabilir
- [ ] 2.5D ve 3D modda telefonda akıcılık (FPS) ve ısınma gözlemi
