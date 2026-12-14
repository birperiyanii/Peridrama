# Teknik Mimari

## Teknoloji
Godot 4.3+ · GDScript · Compatibility işleyici (OpenGL ES 3; eski/düşük donanımlı telefonlarda
en geniş destek) · dikey 720×1280 tuval, `canvas_items` ölçekleme, `expand` en-boy · ETC2/ASTC doku
sıkıştırma (Android için gerekli). Eklenti yok.

## Modüler monolit
```
GameState (autoload)  ── oyun akışı, otomatik kayıt (30 sn + arka plana geçişte), çevrimdışı hesap
  └─ SimEngine        ── tick: ihtiyaç → duygu → istek → UtilityAI → BehaviorTree
       ├─ NeedsSystem, EmotionSystem, DesireSystem, ActivityDB
       ├─ UtilityAI, BTNode/BTSequence/BTWait/BTAction
       ├─ MemorySystem, JournalWriter
       ├─ Relationship (sosyal)
       └─ CharacterData (veri), LifeClock (zaman)
SaveManager           ── sürümlü JSON kayıt
PConfig               ── JSON yapılandırma önbelleği
PSettings             ── oyuncu ayarları (user://settings.cfg), görünüm modu
UI: main_menu.gd, living_room.gd
  └─ RoomViewFactory → RoomView (ortak arayüz)
                        ├─ RoomView2D  (2D çizim)
                        └─ RoomView3D  ("2.5d" ortografik / "3d" perspektif, aynı sahne)
```

## Kurallar
- Simülasyon sınıfları durumsuz (static) sistemler + tek veri nesnesi (`CharacterData`) şeklindedir.
  Sahne ağacına, autoload'a ve **görünüme** bağımlı değildir; testler doğrudan çağırır.
- Görünüm yalnızca `RoomView.set_state(aktivite, duygu, saat)` ile durumu okur. Görünüm modu
  değişince simülasyon hiç etkilenmez.
- Olaylar `SimEngine` sinyalleriyle dışarı verilir; `GameState` bunları arayüze iletir.
- Rastlantı tek bir `RandomNumberGenerator` üzerinden; testlerde sabit tohum (deterministik).
- Sabit değerler `data/configurations/*.json` (simulation, activities, journal_templates, graphics).

## Sosyal altyapı
`CharacterData.relationships`: `other_id → ilişki`. Her ilişki: tür (`player` / `npc` /
`remote_player`), roller (friend, partner, roommate... birden fazla olabilir), 12 boyut (0..1).
Bir karakter aynı anda birçok ilişki taşır; Birlikte Yaşam'da ikinci oyuncu ayrı ilişki olarak
eklenir, NPC ilişkileri korunur. İlişki tek yönlüdür; karşı taraf kendi bakışını kendi kaydında tutar.

## Üç zaman
1. Gerçek yerel saat → saat, tarih, mevsim, gece-gündüz (`LifeClock.local_*`)
2. Günlük yaşam döngüsü → aktivitelerin saat tercihleri (`hour_pref`)
3. Yaşam yaşı → doğum zamanı + yaşam süresi (`LifeClock.age_years`), standart 30 gün

## Görünüm performansı
- 2D: tek `_draw`, 3D işleme yok.
- 2.5D: SubViewport içinde basit 3D sahne, gölge ve MSAA kapalı.
- 3D: gölge ve 2x MSAA açık, kamera her kare güncellenir.
- `render_shrink` ile 3D çözünürlüğü düşürülebilir (graphics.json). Gerçek cihaz ölçümü yapılmadı.

## Derleme
`export_presets.cfg` (Android) + `.github/workflows/android.yml` (test + debug APK). Bkz. BUILD_ANDROID.md.

## Gelecek modüller
Health, Social/NPC simülasyonu (aktif/arka plan/özet seviyeleri), Family, Pets, Economy, World, Multiplayer.
