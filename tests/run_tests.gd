extends SceneTree
## Çekirdek simülasyon testleri (Godot gerektirir).
## Çalıştırma (proje klasöründen):
##   godot --headless --import           # ilk seferde sınıf önbelleğini oluşturur
##   godot --headless -s tests/run_tests.gd
## Çıkış kodu: 0 = hepsi geçti, 1 = en az bir test başarısız.

const T0 := 1_700_000_000.0

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	SaveManager.save_dir = "user://test_saves"
	var tests: Array[Callable] = [
		t_config, t_life_stages, t_needs, t_emotions, t_desires_independent,
		t_personality_differs, t_suggestion_can_be_refused, t_memory_preference,
		t_save_roundtrip_and_recovery, t_catch_up, t_long_absence_not_fatal,
		t_journal_variety, t_sim_runs_without_player,
		t_relationships_coexist, t_v1_save_migration, t_view_mode_resolution,
	]
	for t in tests:
		print("# ", t.get_method())
		t.call()
	print("Sonuç: %d geçti, %d başarısız" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  OK    ", label)
	else:
		_failed += 1
		printerr("  FAIL  ", label)


func _make(seed_value: int, tendencies: Dictionary = {}) -> CharacterData:
	return CharacterData.create_new("Test", {}, tendencies, T0, seed_value)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func t_config() -> void:
	_check(not PConfig.simulation().is_empty(), "simulation.json yüklendi")
	_check(ActivityDB.ids().size() >= 10, "aktiviteler yüklendi")
	_check(not PConfig.journal().is_empty(), "günlük şablonları yüklendi")


func t_life_stages() -> void:
	var day: float = 86400.0
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 0.5 * day, 30.0)) == "infancy", "0.5. gün bebeklik")
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 3.0 * day, 30.0)) == "childhood", "3. gün çocukluk")
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 10.0 * day, 30.0)) == "teen", "10. gün gençlik")
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 20.0 * day, 30.0)) == "adult", "20. gün yetişkinlik")
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 28.0 * day, 30.0)) == "elder", "28. gün yaşlılık")
	_check(LifeClock.stage_for_age(LifeClock.age_years(0.0, 40.0 * day, 60.0)) == "adult", "60 günlük yaşamda 40. gün yetişkinlik")
	_check(LifeClock.age_years(0.0, 400.0 * day, 30.0) <= 80.0, "yaş üst sınırda sabit (otomatik ölüm yok)")


func t_needs() -> void:
	var c := _make(1)
	NeedsSystem.tick(c, 3600.0, false)
	_check(float(c.needs["hunger"]) < 85.0, "açlık 1 saatte azaldı")
	var c2 := _make(2)
	NeedsSystem.tick(c2, 100.0 * 3600.0, true)
	var floor_value: float = float(PConfig.simulation()["offline"]["need_floor"])
	_check(float(c2.needs["hunger"]) >= floor_value, "çevrimdışı ihtiyaç tabanın altına inmedi")
	_check(float(c2.needs["health"]) >= float(PConfig.simulation()["offline"]["health_floor"]), "çevrimdışı sağlık tabanın altına inmedi")
	var c3 := _make(3)
	NeedsSystem.tick(c3, 100.0 * 3600.0, false)
	_check(float(c3.needs["hunger"]) == 0.0, "çevrimiçi ihtiyaç sıfıra inebilir")


func t_emotions() -> void:
	var c := _make(4)
	c.needs["hunger"] = 10.0
	c.needs["social"] = 10.0
	c.needs["fun"] = 10.0
	EmotionSystem.update(c, 3600.0)
	var strong: int = 0
	for k in EmotionSystem.KEYS:
		if float(c.emotions[k]) > 0.2:
			strong += 1
	_check(strong >= 2, "aynı anda birden fazla duygu belirgin (%d)" % strong)


func t_desires_independent() -> void:
	var c := _make(5)
	for id in c.needs.keys():
		c.needs[id] = 100.0
	var rng := _rng(5)
	var created: int = 0
	for i in 200:
		var d: Dictionary = DesireSystem.tick(c, rng, 600.0, T0 + i * 600.0)
		if not d.is_empty():
			created += 1
	_check(created >= 3, "tüm ihtiyaçlar doluyken de istek üretildi (%d)" % created)


func t_personality_differs() -> void:
	var extravert := _make(6)
	extravert.personality["extraversion"] = 1.0
	extravert.personality["talkativeness"] = 1.0
	var introvert := _make(7)
	introvert.personality["extraversion"] = -1.0
	introvert.personality["talkativeness"] = -1.0
	for ch in [extravert, introvert]:
		for id in ch.needs.keys():
			ch.needs[id] = 60.0
		ch.needs["social"] = 40.0
	var ext_count: int = 0
	var int_count: int = 0
	var r1 := _rng(10)
	var r2 := _rng(10)
	for i in 300:
		if UtilityAI.choose(extravert, r1, 15.0, T0)["activity"] == "chat_phone":
			ext_count += 1
		if UtilityAI.choose(introvert, r2, 15.0, T0)["activity"] == "chat_phone":
			int_count += 1
	_check(ext_count > int_count, "dışa dönük karakter daha çok sohbet seçti (%d > %d)" % [ext_count, int_count])


func t_suggestion_can_be_refused() -> void:
	var a := _make(8)
	a.bond()["trust"] = 0.1
	a.bond()["affection"] = 0.1
	a.bond()["annoyance"] = 0.9
	var b := _make(9)
	b.bond()["trust"] = 0.9
	b.bond()["affection"] = 0.9
	b.bond()["annoyance"] = 0.0
	b.needs["hunger"] = 10.0
	var accepted_a: int = 0
	var refused_a: int = 0
	var accepted_b: int = 0
	var r := _rng(11)
	for i in 400:
		var ra: String = UtilityAI.evaluate_suggestion(a, "sleep", r, 12.0, T0)["result"]
		if ra == "accepted":
			accepted_a += 1
		elif ra == "refused":
			refused_a += 1
		if UtilityAI.evaluate_suggestion(b, "eat_meal", r, 12.0, T0)["result"] == "accepted":
			accepted_b += 1
	_check(refused_a > 0, "karakter öneriyi reddedebiliyor (%d ret)" % refused_a)
	_check(accepted_b > 0, "karakter öneriyi kabul edebiliyor (%d kabul)" % accepted_b)
	_check(accepted_b > accepted_a, "bağ ve ihtiyaç kabulü artırıyor (%d > %d)" % [accepted_b, accepted_a])


func t_memory_preference() -> void:
	var c := _make(12)
	for i in 3:
		MemorySystem.add(c, "activity", "read_book", 0.8, 0.7, T0)
		MemorySystem.add(c, "activity", "eat_snack", -0.8, 0.7, T0)
	_check(MemorySystem.preference(c, "read_book", T0) > 0.3, "olumlu anı tercihi artırıyor")
	_check(MemorySystem.preference(c, "eat_snack", T0) < -0.3, "olumsuz anı tercihi azaltıyor")
	_check(MemorySystem.preference(c, "watch_tv", T0) == 0.0, "deneyimsiz aktivitede tarafsız")


func t_save_roundtrip_and_recovery() -> void:
	var c := _make(13)
	MemorySystem.add(c, "activity", "read_book", 0.5, 0.5, T0)
	_check(SaveManager.save(1, c, T0), "ilk kayıt yazıldı")
	_check(SaveManager.save(1, c, T0 + 10.0), "ikinci kayıt yazıldı (.bak oluşur)")
	var loaded: CharacterData = SaveManager.load_slot(1)
	_check(loaded != null and loaded.id == c.id, "kayıt geri yüklendi")
	_check(loaded != null and loaded.memories.size() == 1, "anılar korundu")
	# Ana dosyayı boz: yedekten kurtarılmalı
	var f := FileAccess.open(SaveManager.slot_path(1), FileAccess.WRITE)
	f.store_string("bozuk veri")
	f.close()
	var recovered: CharacterData = SaveManager.load_slot(1)
	_check(recovered != null and recovered.id == c.id, "bozuk ana kayıt yedekten kurtarıldı")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(SaveManager.slot_path(1, suffix))


func t_catch_up() -> void:
	var c := _make(14)
	var sim := SimEngine.new(c, 14)
	var summary: Dictionary = sim.catch_up(10.0 * 3600.0, T0 + 10.0 * 3600.0)
	_check(not summary.is_empty(), "özet üretildi")
	_check(absf(float(summary["hours"]) - 10.0) < 0.01, "geçen süre doğru")
	_check(float(c.needs["health"]) >= 30.0, "sağlık korundu")
	_check(c.memories.size() > 0, "yokluk anısı eklendi")
	_check(c.journal.size() >= 1, "günlük yazıldı")


func t_long_absence_not_fatal() -> void:
	var c := _make(15)
	var sim := SimEngine.new(c, 15)
	var summary: Dictionary = sim.catch_up(60.0 * 86400.0, T0 + 60.0 * 86400.0)
	_check(not summary.is_empty(), "60 günlük yokluk hesaplandı")
	_check(float(c.needs["health"]) >= 30.0, "uzun yokluk sağlığı tabanın altına düşürmedi")
	_check(float(summary["simulated_sec"]) <= float(PConfig.simulation()["offline"]["max_detailed_sec"]), "ayrıntılı hesap sınırlı")


func t_journal_variety() -> void:
	var c := _make(16)
	var texts: Dictionary = {}
	for i in 6:
		var e: Dictionary = JournalWriter.generate(c, _rng(100 + i), T0, T0 + 3600.0, "day")
		c.journal.append(e)
		texts[e["text"]] = true
		_check(str(e["text"]).length() > 10, "giriş %d boş değil" % i)
	_check(texts.size() >= 3, "günlük girişleri çeşitli (%d farklı)" % texts.size())


func t_sim_runs_without_player() -> void:
	var c := _make(17)
	var sim := SimEngine.new(c, 17)
	# Saat gece olabilir (uyku 6 saat sürer); x10 hızla 40.000 sn simüle edilir.
	sim.time_scale = 10.0
	for i in 4000:
		sim.tick(1.0, T0 + float(i) * 10.0)
	_check(sim.activities_finished >= 1, "oyuncu komutu olmadan karakter aktiviteler bitirdi (%d)" % sim.activities_finished)
	_check(c.memories.size() >= 1, "yaşadıkları hafızaya kaydedildi")
	_check(float(c.needs["health"]) > 0.0, "karakter sağlıklı kaldı")


## Karar 2026-12-14: ikinci oyuncu NPC'nin yerini almaz, ayrı ilişki olarak eklenir.
func t_relationships_coexist() -> void:
	var c := _make(18)
	var npc: Dictionary = c.relationship_with("npc:deniz", Relationship.KIND_NPC, T0)
	Relationship.add_role(npc, "partner")
	Relationship.set_dim(npc, "affection", 0.8)
	var remote: Dictionary = c.relationship_with("remote:oyuncu2", Relationship.KIND_REMOTE, T0)
	Relationship.add_role(remote, "roommate")
	Relationship.set_dim(remote, "trust", 0.4)
	_check(c.relationships.size() == 3, "oyuncu + NPC + ikinci oyuncu ilişkisi yan yana (%d)" % c.relationships.size())
	_check(Relationship.has_role(c.relationships["npc:deniz"], "partner"), "NPC ilişkisi korundu")
	_check(Relationship.get_dim(c.relationships["npc:deniz"], "affection") == 0.8, "NPC ilişki boyutu değişmedi")
	_check(c.relationships_of_kind(Relationship.KIND_REMOTE).size() == 1, "ikinci oyuncu ayrı ilişki")
	var again: Dictionary = c.relationship_with("npc:deniz", Relationship.KIND_NPC, T0 + 5.0)
	_check(again["since"] == T0, "var olan ilişki yeniden oluşturulmuyor")
	var loaded := CharacterData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(loaded.relationships.size() == 3, "ilişkiler kayıttan geri yüklendi")
	_check(Relationship.get_dim(loaded.relationships["remote:oyuncu2"], "trust") == 0.4, "ikinci oyuncu ilişkisi korundu")


func t_v1_save_migration() -> void:
	var c := _make(19)
	var old: Dictionary = c.to_dict()
	old.erase("relationships")
	old["data_version"] = 1
	old["player_bond"] = {"trust": 0.7, "affection": 0.6, "attachment": 0.2, "familiarity": 0.1, "annoyance": 0.0}
	var migrated := CharacterData.from_dict(old)
	_check(migrated.relationships.has(CharacterData.PLAYER_ID), "v1 oyuncu bağı ilişkiye dönüştü")
	_check(absf(float(migrated.bond()["trust"]) - 0.7) < 0.0001, "v1 güven değeri korundu")
	_check(migrated.bond().has("romantic_attraction"), "yeni boyutlar eklendi")


func t_view_mode_resolution() -> void:
	_check(PSettings.auto_view_mode_for(false, 16.0) == "3d", "masaüstü -> 3D")
	_check(PSettings.auto_view_mode_for(true, 2.0) == "2d", "2 GB telefon -> 2D")
	_check(PSettings.auto_view_mode_for(true, 4.0) == "2.5d", "4 GB telefon -> 2.5D")
	_check(PSettings.auto_view_mode_for(true, 8.0) == "3d", "8 GB telefon -> 3D")
	_check(PSettings.auto_view_mode_for(true, -1.0) == "2.5d", "bellek bilinmiyorsa -> 2.5D")
	_check(PSettings.VIEW_MODES.has("2d") and PSettings.VIEW_MODES.has("3d"), "görünüm modları tanımlı")
