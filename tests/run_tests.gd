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
		t_age_inverse, t_mode_dream_child_adopted, t_mode_timeless, t_touch_reactions, t_rooms_config,
		t_economy_wallet, t_shop_and_inventory, t_decor_placement, t_age_appropriate, t_weather,
		t_v3_migration_economy, t_first_journal_and_stage,
		t_pets_basics, t_pet_care_and_refusal, t_pet_offline_never_dies, t_pet_character_activities,
		t_pets_in_sim, t_stray_trust, t_minigame_rewards, t_minigame_consent, t_memory_deck,
		t_achievements_once, t_player_only_not_chosen, t_v4_migration_progress,
		t_health_start_and_recover, t_health_blocks_and_treat, t_health_triggers, t_health_offline_safe,
		t_health_risk_and_traits, t_medicine_flow,
		t_dreams, t_dream_from_sleep, t_personality_drift_and_reflection, t_life_end_not_sudden,
		t_life_end_paused_and_young, t_pet_farewell, t_life_archive,
		t_social_cast, t_social_two_sided, t_social_romance_adults_only, t_social_move_in,
		t_social_daily, t_social_autonomous,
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


## Test karakteri: genel testler için 25 yaşında bir yetişkin (yaş kısıtları etkilemesin).
func _make(seed_value: int, tendencies: Dictionary = {}) -> CharacterData:
	var c := CharacterData.create_new("Test", {}, tendencies, T0, seed_value)
	c.start_at_age(25.0, T0)
	c.age_years(T0)
	return c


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
	var a: Dictionary = PConfig.graphics()["auto"]
	_check(PSettings.auto_view_mode_for(false, 16.0) == str(a["desktop"]), "masaüstü -> yapılandırmadaki mod")
	_check(PSettings.auto_view_mode_for(true, -1.0) == str(a["unknown"]), "bellek bilinmiyorsa -> yapılandırmadaki mod")
	_check(PSettings.auto_view_mode_for(true, 2.0) == "2d", "2 GB telefon -> 2D")
	_check(PSettings.VIEW_MODES.has("2d") and PSettings.VIEW_MODES.has("3d"), "görünüm modları tanımlı")


func t_age_inverse() -> void:
	for total in [30.0, 60.0, 90.0]:
		for age in [0.0, 2.5, 5.0, 12.0, 30.0, 65.0]:
			var secs: float = LifeClock.seconds_for_age(age, total)
			var back: float = LifeClock.age_years(0.0, secs, total)
			_check(absf(back - age) < 0.01, "yaş tersi %.0f gün / %.1f yaş (%.2f)" % [total, age, back])


func t_mode_dream_child_adopted() -> void:
	var c := _make(30)
	c.setup_mode("dream_child", {"life_days": 60, "origin": "adopted", "start_age": 5.0}, T0)
	_check(c.mode == "dream_child" and c.life_total_days == 60.0, "mod ve yaşam süresi kaydedildi")
	_check(absf(c.age_years(T0) - 5.0) < 0.05, "evlat edinilen çocuk 5 yaşında başlıyor (%.2f)" % c.age_years(T0))
	_check(c.stage(T0) == "childhood", "evre çocukluk")
	_check(float(c.bond()["trust"]) < 0.2, "evlat edinilen çocuğun güveni düşük başlıyor")
	_check(c.memories.size() == 1 and str(c.memories[0]["activity"]) == "adopted", "evlat edinme anısı var")
	var b := _make(31)
	b.setup_mode("dream_child", {"life_days": 30, "origin": "biological"}, T0)
	_check(b.age_years(T0) < 0.01, "biyolojik çocuk doğumla başlıyor")
	_check(not b.can_change_life_length(), "Hayalimdeki Çocuk'ta yaşam süresi sonradan değişmez")


func t_mode_timeless() -> void:
	var c := _make(32)
	c.setup_mode("timeless", {"life_days": 30, "start_age": 20.0}, T0)
	_check(absf(c.age_years(T0) - 20.0) < 0.05, "başlangıç yaşı 20")
	var t1: float = T0 + 86400.0
	var age1: float = c.age_years(t1)
	_check(c.change_life_length(90.0, t1), "yaşam süresi değiştirilebiliyor")
	_check(absf(c.age_years(t1) - age1) < 0.05, "süre değişince şimdiki yaş korunuyor")
	_check(c.life_total_days == 90.0, "yeni süre 90 gün")
	_check(c.set_aging_paused(true, t1), "yaşlanma durduruldu")
	var frozen: float = c.age_years(t1)
	_check(absf(c.age_years(t1 + 5.0 * 86400.0) - frozen) < 0.001, "durdurulunca yaş artmıyor")
	_check(c.set_aging_paused(false, t1 + 5.0 * 86400.0), "yaşlanma yeniden başladı")
	_check(c.age_years(t1 + 6.0 * 86400.0) > frozen, "yeniden başlayınca yaş artıyor")
	var loaded := CharacterData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(absf(loaded.age_years(t1 + 6.0 * 86400.0) - c.age_years(t1 + 6.0 * 86400.0)) < 0.001, "yaş kayıttan aynen dönüyor")
	var classic := _make(33)
	classic.setup_mode("classic", {"life_days": 30}, T0)
	_check(not classic.set_aging_paused(true, T0), "Klasik Yaşam'da yaşlanma durdurulamaz")
	_check(not classic.change_life_length(60.0, T0), "Klasik Yaşam'da süre değişmez")


func t_touch_reactions() -> void:
	var c := _make(34)
	var sim := SimEngine.new(c, 34)
	var before: float = float(c.bond()["affection"])
	_check(sim.touch(T0) == "happy", "dokununca mutlu")
	_check(float(c.bond()["affection"]) > before, "dokunmak sevgiyi artırıyor")
	var last: String = ""
	for i in 12:
		last = sim.touch(T0 + 0.1 * i)
	_check(last == "annoyed", "çok sık dokununca bunalıyor")
	sim.start_activity("sleep")
	_check(sim.touch(T0 + 100.0) == "sleeping", "uyurken uyanmıyor")


func t_rooms_config() -> void:
	var ids: Array = RoomActivity.room_ids()
	_check(ids == ["living", "kitchen", "bedroom", "bathroom", "garden"], "beş oda doğru sırada")
	var all_ok: bool = true
	for r in RoomActivity.rooms():
		for a in r.get("actions", []):
			if ActivityDB.get_def(str(a["activity"])).is_empty():
				all_ok = false
			if not ResourceLoader.exists("res://assets/items/%s.svg" % str(a["item"])):
				all_ok = false
	_check(all_ok, "oda eylemleri geçerli aktivite ve görsellere bağlı")
	var rooms_ok: bool = true
	for act in ActivityDB.ids():
		var room: String = RoomActivity.room_for(act)
		if room != "" and room != "outside" and not ids.has(room):
			rooms_ok = false
		if room == "outside" and not ActivityDB.get_def(act).has("place_label"):
			rooms_ok = false
	_check(rooms_ok, "her aktivitenin odası tanımlı")
	var modes: Array = PConfig.load_json("res://data/configurations/modes.json").get("modes", [])
	_check(modes.size() == 6, "altı mod tanımlı")


func t_economy_wallet() -> void:
	var c := _make(40)
	var start: Dictionary = PConfig.load_json("res://data/configurations/economy.json")["start_wallet"]
	_check(Wallet.balance(c, "silver") == int(start["silver"]), "başlangıç gümüşü")
	_check(Inventory.count(c, "item_apple") > 0, "başlangıç yiyecekleri")
	_check(c.wardrobe.has("shirt_coral"), "başlangıç tişörtü")
	Wallet.add(c, {"silver": 250})
	var s0: int = Wallet.balance(c, "silver")
	var g0: int = Wallet.balance(c, "gold")
	_check(Wallet.exchange(c, "silver"), "100 gümüş → 1 altın")
	_check(Wallet.balance(c, "silver") == s0 - 100 and Wallet.balance(c, "gold") == g0 + 1, "dönüşüm doğru")
	_check(not Wallet.spend(c, {"diamond": 5}), "yetmeyen bakiye harcanamaz")
	_check(Wallet.balance(c, "diamond") == 0, "bakiye eksiye düşmez")
	_check(c.money == 0, "karakterin kendi parası ayrı")


func t_shop_and_inventory() -> void:
	var c := _make(41)
	var apples: int = Inventory.count(c, "item_apple")
	_check(Shop.buy(c, "item_apple") == "ok", "elma alındı")
	_check(Inventory.count(c, "item_apple") == apples + 1, "envantere eklendi")
	_check(Shop.buy(c, "shirt_coral") == "owned", "sahip olunan kıyafet yeniden alınmaz")
	Wallet.add(c, {"gold": 10})
	_check(Shop.buy(c, "acc_glasses") == "ok" and c.wardrobe.has("acc_glasses"), "gözlük gardıroba eklendi")
	c.player_wallet = {"silver": 0, "gold": 0, "diamond": 0}
	_check(Shop.buy(c, "item_cake") == "no_money", "para yoksa alınamaz")
	_check(Inventory.take(c, "item_apple"), "elma tüketildi")
	_check(not Inventory.take(c, "item_cake"), "olmayan eşya tüketilemez")
	c.age_cache = 1.5
	_check(Inventory.foods_for(c).has("item_bottle"), "bebek biberon alabilir")
	c.age_cache = 20.0
	_check(not Inventory.foods_for(c).has("item_bottle"), "yetişkine biberon önerilmez")


func t_decor_placement() -> void:
	var c := _make(42)
	Wallet.add(c, {"gold": 10})
	_check(Shop.buy(c, "decor_clock") == "ok", "saat alındı")
	_check(Inventory.place_decor(c, "decor_clock", "living") == "wall", "saat duvara asıldı")
	_check(Inventory.decor_room(c, "decor_clock") == "living", "saatin odası kayıtlı")
	_check(Inventory.place_decor(c, "decor_clock", "kitchen") == "", "mutfakta duvar yuvası yok")
	_check(Inventory.decor_room(c, "decor_clock") == "", "yer bulunamayınca saat kutuda kalır")
	_check(Inventory.place_decor(c, "decor_clock", "bedroom") == "wall", "yatak odasına taşındı")
	Inventory.remove_decor(c, "decor_clock")
	_check(Inventory.decor_room(c, "decor_clock") == "", "kaldırıldı")


func t_age_appropriate() -> void:
	var c := _make(43)
	c.age_cache = 1.0
	_check(not ActivityDB.is_eligible(c, "chat_phone"), "bebek telefonla konuşmaz")
	_check(not ActivityDB.is_eligible(c, "read_book"), "bebek kitap okumaz")
	_check(ActivityDB.is_eligible(c, "play_toys"), "bebek oyuncaklarla oynar")
	c.age_cache = 30.0
	_check(not ActivityDB.is_eligible(c, "play_toys"), "yetişkin oyuncak küplerle oynamaz")
	_check(ActivityDB.is_eligible(c, "chat_phone"), "yetişkin telefonla konuşur")
	var baby := _make(44)
	baby.setup_mode("classic", {"life_days": 30}, T0)
	var r := _rng(44)
	var bad: int = 0
	for i in 200:
		var a: String = UtilityAI.choose(baby, r, 15.0, T0)["activity"]
		if a == "chat_phone" or a == "play_game" or a == "read_book" or a == "watch_tv":
			bad += 1
	_check(bad == 0, "bebek yaşa uygun olmayan etkinlik seçmiyor (%d)" % bad)


func t_weather() -> void:
	var w1: Dictionary = Weather.at(T0)
	var w2: Dictionary = Weather.at(T0 + 60.0)
	_check(w1["kind"] == w2["kind"], "aynı saat diliminde hava aynı")
	var kinds: Dictionary = {}
	for i in 120:
		kinds[Weather.at(T0 + i * 6.0 * 3600.0)["kind"]] = true
	_check(kinds.size() >= 3, "hava değişiyor (%d tür)" % kinds.size())
	UtilityAI.weather = "storm"
	var c := _make(45)
	var sc: Dictionary = UtilityAI.score_all(c, 12.0, T0)
	UtilityAI.weather = "sunny"
	var sc2: Dictionary = UtilityAI.score_all(c, 12.0, T0)
	_check(float(sc["garden_play"]["total"]) < float(sc2["garden_play"]["total"]), "fırtınada bahçe oyunu daha az çekici")


func t_v3_migration_economy() -> void:
	var c := _make(46)
	var old: Dictionary = c.to_dict()
	for k in ["player_wallet", "inventory", "wardrobe", "decor", "money", "last_gift_day", "last_stage"]:
		old.erase(k)
	old["appearance"] = {"skin_color": "#e0aa7e"}
	var m := CharacterData.from_dict(old)
	_check(Wallet.balance(m, "silver") > 0, "eski kayda başlangıç cüzdanı verildi")
	_check(m.wardrobe.has("shirt_coral"), "eski kayda gardırop verildi")
	_check(str(m.appearance.get("hair_style", "")) == "short", "eski kayda saç modeli varsayılanı")
	_check(str(m.appearance.get("skin_color", "")) == "#e0aa7e", "eski görünüş korundu")


func t_first_journal_and_stage() -> void:
	var c := _make(47)
	c.setup_mode("dream_child", {"life_days": 30, "origin": "adopted", "start_age": 5.0}, T0)
	var sim := SimEngine.new(c, 47)
	sim.write_first_entry(T0)
	_check(c.journal.size() == 1 and str(c.journal[0]["text"]).find("Yeni bir evdeyim") >= 0, "evlat edinilen çocuğun ilk günlüğü")
	sim.mark_stage_change("teen", T0 + 100.0)
	_check(c.journal.size() == 2, "yaşam dönümü günlüğe yazıldı")
	var found: bool = false
	for mm in c.memories:
		if str(mm["activity"]) == "stage_teen":
			found = true
	_check(found, "yaşam dönümü anısı")



# ---------------------------------------------------------------- Paket 2

func t_pets_basics() -> void:
	var c := _make(60)
	var r := _rng(60)
	var cat: Dictionary = PetSim.adopt(c, "cat", "Pamuk", T0, r)
	_check(not cat.is_empty() and c.pets.size() == 1, "kedi sahiplenildi")
	_check(c.relationships.has("pet:" + str(cat["id"])) and str(c.relationships["pet:" + str(cat["id"])]["kind"]) == "pet", "karakterin hayvanla ilişkisi var")
	_check(Progress.collected(c, "species").has("cat"), "koleksiyona tür eklendi")
	var dog: Dictionary = PetSim.adopt(c, "dog", "", T0, r)
	_check(not dog.is_empty() and str(dog["name"]) != "", "isimsiz hayvana ad önerildi")
	_check(PetSim.adopt(c, "fish", "Blup", T0, r).is_empty(), "en fazla 2 hayvan")
	_check(PetSim.adopt(_make(61), "dragon", "X", T0, r).is_empty(), "bilinmeyen tür reddedildi")
	var other: Dictionary = PetSim.create("cat", "B", T0, _rng(999))
	_check(other["personality"].hash() != cat["personality"].hash(), "aynı türden iki hayvanın kişiliği farklı")
	PetSim.tick(c, 10.0 * 3600.0, T0 + 36000.0, r)
	_check(float(cat["needs"]["hunger"]) < 80.0, "hayvan acıktı")
	_check(float(cat["needs"]["hunger"]) >= PetSim.need_floor(), "ihtiyaç tabanın altına inmedi")
	_check(PetSim.stage(cat, T0)["id"] == "baby", "yeni hayvan yavru")
	_check(PetSim.stage(cat, T0 + 15.0 * 86400.0)["id"] == "adult", "15 gün sonra yetişkin kedi")


func t_pet_care_and_refusal() -> void:
	var c := _make(62)
	var r := _rng(62)
	var cat: Dictionary = PetSim.adopt(c, "cat", "Pamuk", T0, r)
	cat["activity"] = "idle"
	cat["needs"]["hunger"] = 30.0
	Inventory.add(c, "pet_kibble", 3)
	var before: int = Inventory.count(c, "pet_kibble")
	_check(PetSim.feed(c, cat, "pet_carrot", T0, r) == "wrong_food", "kedi havuç yemez")
	_check(PetSim.feed(c, cat, "pet_kibble", T0, r) == "accepted", "aç kedi mamayı yedi")
	_check(Inventory.count(c, "pet_kibble") == before - 1, "mama envanterden düştü")
	cat["needs"]["hunger"] = 95.0
	cat["activity"] = "idle"
	_check(PetSim.feed(c, cat, "pet_kibble", T0, r) == "full", "tok kedi reddetti")
	cat["activity"] = "sleep"
	_check(PetSim.touch(c, cat, T0, r) == "sleeping", "uyuyan kedi uyanmadı")
	cat["activity"] = "idle"
	cat["bond_player"]["trust"] = 0.8
	var results: Dictionary = {}
	for i in 12:
		results[PetSim.touch(c, cat, T0 + i * 0.2, r)] = true
	_check(results.has("happy") and results.has("annoyed"), "çok sık sevilince bunalıyor")
	cat["needs"]["energy"] = 10.0
	_check(PetSim.play(c, cat, T0, r) == "tired", "yorgun kedi oynamadı")
	var fish: Dictionary = PetSim.create("fish", "Blup", T0, r)
	_check(PetSim.play(c, fish, T0, r) == "cant", "balıkla top oynanmaz")
	fish["needs"]["hygiene"] = 20.0
	_check(PetSim.clean(c, fish, "clean", r) == "accepted" and float(fish["needs"]["hygiene"]) == 100.0, "fanus temizlendi")


func t_pet_offline_never_dies() -> void:
	var c := _make(63)
	var r := _rng(63)
	var dog: Dictionary = PetSim.adopt(c, "dog", "Karamel", T0, r)
	var summary: Dictionary = PetSim.catch_up(c, 10.0 * 86400.0, T0 + 10.0 * 86400.0, r)
	_check(c.pets.size() == 1, "10 gün sonra hayvan hâlâ evde")
	var ok: bool = true
	for n in PetSim.NEED_IDS:
		if float(dog["needs"][n]) < PetSim.need_floor() - 0.01:
			ok = false
	_check(ok, "çevrimdışı ihtiyaçlar tabanda kaldı")
	_check(summary.has(str(dog["id"])), "sen yokken özetinde hayvan var")
	_check(float(dog["needs"]["hunger"]) > 30.0, "karakter hayvanı besledi (kap doldu)")


func t_pet_character_activities() -> void:
	var c := _make(64)
	var r := _rng(64)
	_check(not ActivityDB.is_eligible(c, "pet_play"), "hayvan yokken hayvanla oynanmaz")
	var dog: Dictionary = PetSim.adopt(c, "dog", "Zeytin", T0, r)
	_check(ActivityDB.is_eligible(c, "pet_play"), "köpekle oynanabilir")
	_check(not ActivityDB.is_eligible(c, "pet_watch"), "köpek için fanus izleme yok")
	dog["needs"]["hunger"] = 90.0
	_check(not ActivityDB.is_eligible(c, "pet_feed"), "tok hayvan beslenmez")
	dog["needs"]["hunger"] = 20.0
	_check(ActivityDB.is_eligible(c, "pet_feed"), "aç hayvanı karakter besleyebilir")
	var before: float = float(dog["bond_char"]["closeness"])
	PetSim.on_character_activity(c, "pet_cuddle", T0, r)
	_check(float(dog["bond_char"]["closeness"]) > before, "sevmek yakınlığı artırdı")
	PetSim.on_character_activity(c, "pet_feed", T0, r)
	_check(int(dog["bond_char"].size()) > 0 and int(dog["bowl"]) >= 2, "karakter kabı doldurdu")
	c.emotions["sadness"] = 0.9
	dog["bond_char"]["closeness"] = 0.9
	var comforted: bool = false
	for i in 40:
		PetSim._choose(c, dog, T0 + 3600.0 * 15.0, r)
		if str(dog["activity"]) == "comfort":
			comforted = true
	_check(comforted, "üzgün karakterin yanına yatıyor")


func t_pets_in_sim() -> void:
	var c := _make(65)
	var sim := SimEngine.new(c, 65)
	sim.time_scale = 60.0
	PetSim.adopt(c, "dog", "Lokum", T0, sim.rng)
	PetSim.adopt(c, "bird", "Cik", T0, sim.rng)
	var acts: Dictionary = {}
	for i in 1500:
		sim.tick(1.0, T0 + float(i))
		acts[str(c.pets[0]["activity"])] = true
	_check(acts.size() >= 2, "köpek farklı şeyler yapıyor (%d)" % acts.size())
	_check(str(c.pets[1]["room"]) == "living", "kuş kafesinde, oturma odasında")
	var d: Dictionary = c.to_dict()
	var back := CharacterData.from_dict(d)
	_check(back.pets.size() == 2 and str(back.pets[0]["name"]) == "Lokum", "hayvanlar kayda yazıldı ve okundu")


func t_stray_trust() -> void:
	var c := _make(66)
	var r := _rng(66)
	var appeared: bool = false
	var day: int = 0
	while day < 30 and not appeared:
		appeared = PetSim.daily_stray(c, T0 + day * 86400.0, r)
		day += 1
	_check(appeared and PetSim.has_stray(c), "bahçeye sahipsiz hayvan geldi")
	_check(not PetSim.daily_stray(c, T0 + (day - 1) * 86400.0, r), "aynı gün tekrar kontrol edilmez")
	var food: String = str(PetSim.species_def(str(c.stray["species"]))["foods"][0])
	Inventory.add(c, food, 5)
	var t: float = T0 + (day - 1) * 86400.0
	_check(PetSim.feed_stray(c, food, t) == "fed", "ilk gün beslendi")
	_check(PetSim.feed_stray(c, food, t + 60.0) == "already", "aynı gün ikinci kez beslenmez")
	_check(PetSim.adopt_stray(c, "Duman", t, r).is_empty(), "güvenmeden sahiplenilmez")
	PetSim.feed_stray(c, food, t + 86400.0)
	var last: String = PetSim.feed_stray(c, food, t + 2.0 * 86400.0)
	_check(last == "ready", "üç günde güven tamam")
	var p: Dictionary = PetSim.adopt_stray(c, "Duman", t + 2.0 * 86400.0, r)
	_check(not p.is_empty() and not PetSim.has_stray(c), "sokak hayvanı sahiplenildi")
	_check(Progress.stat(c, "stray_adopted") == 1, "sayaç arttı")


func t_minigame_rewards() -> void:
	var c := _make(67)
	var r0: Dictionary = MiniGames.reward_for(c, "fruit_catch", 0, T0)
	_check(int(r0.get("silver", 0)) >= 3, "0 puan da ödül verir (ceza yok)")
	_check(int(r0.get("gold", 0)) == 1, "günün ilk oyunu Altın verir")
	var big: Dictionary = MiniGames.reward_for(c, "fruit_catch", 100000, T0)
	_check(int(big["silver"]) <= 40, "ödülün üst sınırı var")
	MiniGames.record(c, "fruit_catch", 25, T0)
	_check(MiniGames.best(c, "fruit_catch") == 25 and MiniGames.plays(c, "fruit_catch") == 1, "en iyi skor kaydedildi")
	var r2: Dictionary = MiniGames.record(c, "fruit_catch", 10, T0 + 60.0)
	_check(MiniGames.best(c, "fruit_catch") == 25 and not r2.has("gold"), "aynı gün ikinci oyun Altın vermez")
	_check(float(c.skills.get("dexterity", 0.0)) > 0.0, "el becerisi gelişti")
	for i in 200:
		MiniGames.record(c, "fruit_catch", 50, T0 + 100.0 + i)
	_check(float(c.skills["dexterity"]) <= 1.0, "beceri 1'i geçmez")
	_check(MiniGames.theme_items("fruit_catch", "infancy", "Kış").has("mg_duck"), "bebek teması")
	_check(MiniGames.theme_items("season_fest", "adult", "Kış") == ["mg_snowflake"], "kış şenliği kar taneleri")


func t_minigame_consent() -> void:
	var c := _make(68)
	var sim := SimEngine.new(c, 68)
	sim.start_activity("sleep")
	_check(MiniGames.ask_character(c, sim, T0) == "sleeping", "uyuyan karakter oynamaz")
	sim.start_activity("idle")
	c.needs["energy"] = 5.0
	_check(MiniGames.ask_character(c, sim, T0) == "tired", "çok yorgun karakter oynamaz")
	c.needs["energy"] = 90.0
	var seen: Dictionary = {}
	for i in 40:
		seen[MiniGames.ask_character(c, sim, T0 + i)] = true
		sim.start_activity("idle")
	_check(seen.has("accepted"), "dinlenmiş karakter oynamayı kabul edebiliyor")
	var mem: Dictionary = MiniGames.apply_to_character(c, "fruit_catch", 30, true, T0)
	_check(str(mem["type"]) == "minigame", "oyun anısı oluştu")


func t_memory_deck() -> void:
	var deck := MemoryDeck.new(["a", "b", "c", "d", "e", "f", "g"], 6, _rng(69))
	_check(deck.cards.size() == 12, "6 çift = 12 kart")
	var a_idx: Array = []
	for i in deck.cards.size():
		if deck.cards[i] == deck.cards[0]:
			a_idx.append(i)
	_check(a_idx.size() == 2, "her simgeden iki kart")
	var other: int = 1 if deck.cards[1] != deck.cards[0] else 2
	_check(deck.flip(0) == "first", "ilk kart")
	_check(deck.flip(0) == "ignored", "aynı kart iki kez açılmaz")
	_check(deck.flip(other) == "miss", "eş değil")
	_check(deck.flip(3) == "ignored", "iki kart açıkken üçüncü açılmaz")
	deck.hide_open()
	_check(deck.flip(int(a_idx[0])) == "first" and deck.flip(int(a_idx[1])) == "match", "eşler bulundu")
	_check(deck.matched_pairs() == 1, "1 çift tamam")
	_check(deck.score(9999.0) >= 10 and deck.score(0.0) <= 120, "puan sınırlar içinde")


func t_achievements_once() -> void:
	var c := _make(70)
	_check(Achievements.check(c, T0).is_empty(), "başta rozet yok")
	c.stats["touches"] = 50
	c.stats["mg_plays"] = 1
	var got: Array = Achievements.check(c, T0)
	var ids: Array = []
	for a in got:
		ids.append(str(a["id"]))
	_check(ids.has("touch_50") and ids.has("mg_first"), "koşulu sağlanan rozetler açıldı")
	_check(Achievements.check(c, T0 + 1.0).is_empty(), "rozet ikinci kez açılmaz")
	Progress.collect(c, "weather", "sunny")
	Progress.collect(c, "weather", "rainbow")
	_check(Progress.stat(c, "weather_count") == 1, "gökkuşağı hava türü sayılmaz")
	for w in ["cloudy", "rain", "snow", "storm"]:
		Progress.collect(c, "weather", w)
	var got2: Array = Achievements.check(c, T0 + 2.0)
	var ids2: Array = []
	for a in got2:
		ids2.append(str(a["id"]))
	_check(ids2.has("weather_all"), "her havada rozeti")
	_check(Achievements.progress_of(c, Achievements.get_def("journal_10")) < 1.0, "ilerleme oranı hesaplanıyor")


func t_player_only_not_chosen() -> void:
	var c := _make(71)
	var r := _rng(71)
	c.needs["fun"] = 5.0
	c.needs["social"] = 5.0
	var picked: bool = false
	for i in 300:
		if UtilityAI.choose(c, r, 15.0, T0)["activity"] == "play_together":
			picked = true
	_check(not picked, "karakter 'seninle oynuyor'u kendi kendine seçmiyor")
	var desires_ok: bool = true
	for i in 200:
		var d: Dictionary = DesireSystem._create(c, r, T0, PConfig.simulation()["desire"])
		if not d.is_empty() and str(d["activity"]).begins_with("pet_"):
			desires_ok = false
		c.desires.clear()
	_check(desires_ok, "hayvan yokken hayvan isteği doğmuyor")


func t_v4_migration_progress() -> void:
	var c := _make(72)
	var old: Dictionary = c.to_dict()
	for k in ["pets", "stray", "stats", "achievements", "collection", "minigames", "skills"]:
		old.erase(k)
	old["data_version"] = 4
	var m := CharacterData.from_dict(old)
	_check(m.pets.is_empty() and m.stats.is_empty() and m.achievements.is_empty(), "v4 kayıt yeni alanlarla açıldı")
	_check(Wallet.balance(m, "silver") == Wallet.balance(c, "silver"), "cüzdan korundu")
	_check(CharacterData.DATA_VERSION >= 5, "kayıt sürümü en az 5")



# ---------------------------------------------------------------- Paket 3: sağlık

func t_health_start_and_recover() -> void:
	var c := _make(80)
	var r := _rng(80)
	_check(not HealthSystem.is_sick(c), "başta sağlıklı")
	var cond: Dictionary = HealthSystem.start(c, "cold", T0, r)
	_check(HealthSystem.is_sick(c) and HealthSystem.look(c) == "cold", "soğuk algınlığı başladı, görünüşü var")
	_check(HealthSystem.start(c, "cold", T0, r).is_empty(), "aynı hastalık iki kez başlamaz")
	var e0: float = float(c.needs["energy"])
	var h0: float = float(c.needs["health"])
	HealthSystem.tick(c, 3600.0, T0 + 3600.0, r)
	_check(float(c.needs["health"]) < h0, "hastalık sağlığı azaltıyor")
	_check(float(c.needs["energy"]) < e0, "enerji daha hızlı düşüyor")
	# Uzun adım "uygulama kapalı" olarak verilir: yeni hastalık başlamaz, yalnızca iyileşme ilerler.
	var events: Array = HealthSystem.tick(c, float(cond["total"]) + 10.0, T0 + 200000.0, r, true)
	var recovered: bool = false
	for ev in events:
		if str(ev["event"]) == "recovered":
			recovered = true
	_check(recovered and not HealthSystem.is_sick(c), "süre dolunca iyileşti")
	_check(float(HealthSystem.state(c)["history"][0]["ended"]) > 0.0, "geçmişe iyileşme yazıldı")
	var found: bool = false
	for m in c.memories:
		if str(m["type"]) == "health_recovered":
			found = true
	_check(found, "iyileşme anısı")


func t_health_blocks_and_treat() -> void:
	var c := _make(81)
	var r := _rng(81)
	_check(ActivityDB.is_eligible(c, "garden_play"), "sağlıklıyken bahçede oynar")
	HealthSystem.start(c, "flu", T0, r)
	_check(not ActivityDB.is_eligible(c, "garden_play"), "gripken bahçede oynamaz")
	_check(ActivityDB.is_eligible(c, "take_medicine"), "hastayken ilaç içilebilir")
	var cond: Dictionary = HealthSystem.active(c)[0]
	var before: float = float(cond["left"])
	var helped: Array = HealthSystem.treat(c, "item_medicine")
	_check(helped.has("flu") and float(cond["left"]) < before, "ilaç iyileşmeyi hızlandırdı")
	var mid: float = float(cond["left"])
	HealthSystem.treat(c, "item_medicine")
	var drop2: float = mid - float(cond["left"])
	_check(drop2 < before - mid, "aynı ilacın tekrarı daha az etkili")
	_check(HealthSystem.treat(c, "item_bandage").is_empty(), "yara bandı grip için işe yaramaz")
	var c2 := _make(82)
	_check(not ActivityDB.is_eligible(c2, "take_medicine"), "sağlıklıyken ilaç yok")


func t_health_triggers() -> void:
	var c := _make(83)
	var r := _rng(83)
	var sick: Dictionary = {}
	for i in 4:
		sick = HealthSystem.on_eat(c, "item_cake", T0 + i * 600.0, r)
	_check(not sick.is_empty() and str(sick["id"]) == "stomachache", "kısa sürede çok yemek mide ağrısı yaptı")
	var c2 := _make(84)
	var falls: int = 0
	for i in 400:
		if not HealthSystem.on_activity(c2, "garden_play", T0, r).is_empty():
			falls += 1
			HealthSystem.state(c2)["conditions"] = []
	_check(falls > 0 and falls < 80, "bahçede bazen düşüyor (%d/400)" % falls)
	HealthSystem.on_activity(c2, "brush_teeth", T0 + 50.0, r)
	_check(float(HealthSystem.state(c2)["last_brush"]) == T0 + 50.0, "diş fırçalama kaydedildi")
	var c3 := _make(85)
	c3.emotions["sadness"] = 0.9
	for i in 12:
		HealthSystem.tick(c3, 3600.0, T0 + i * 3600.0, r)
		c3.emotions["sadness"] = 0.9
	_check(HealthSystem.has(c3, "blue_period"), "uzun üzüntü hüzünlü döneme dönüştü")


func t_health_offline_safe() -> void:
	var c := _make(86)
	var r := _rng(86)
	HealthSystem.start(c, "flu", T0, r)
	c.needs["health"] = 40.0
	var sim := SimEngine.new(c, 86)
	sim.catch_up(5.0 * 86400.0, T0 + 5.0 * 86400.0)
	_check(float(c.needs["health"]) >= float(PConfig.simulation()["offline"]["health_floor"]) - 0.01, "çevrimdışı sağlık tabanın altına inmedi")
	_check(not HealthSystem.has(c, "flu"), "yokken grip geçti")
	var started_offline: int = 0
	var c2 := _make(87)
	for i in 50:
		HealthSystem.tick(c2, 3600.0, T0 + i * 3600.0, r, true)
	started_offline = HealthSystem.active(c2).size()
	_check(started_offline == 0, "uygulama kapalıyken yeni hastalık başlamıyor")


func t_health_risk_and_traits() -> void:
	var c := _make(88)
	var d: Dictionary = HealthSystem.def("cold")
	var base: float = HealthSystem.risk(c, d, T0)
	c.needs["hygiene"] = 10.0
	_check(HealthSystem.risk(c, d, T0) > base, "temizlik düşükse soğuk algınlığı riski artar")
	var t: Dictionary = HealthSystem.def("toothache")
	HealthSystem.state(c)["last_brush"] = T0
	var r1: float = HealthSystem.risk(c, t, T0 + 3600.0)
	HealthSystem.state(c)["sweets"] = [T0, T0 + 10.0, T0 + 20.0]
	var r2: float = HealthSystem.risk(c, t, T0 + 50.0 * 3600.0)
	_check(r2 > r1, "tatlı ve fırçalamamak diş riskini artırıyor")
	var with_trait: int = 0
	for i in 400:
		var x := CharacterData.create_new("T%d" % i, {}, {}, T0 + i, 1000 + i)
		if HealthSystem.has_trait(x, "asthma"):
			with_trait += 1
	_check(with_trait > 3 and with_trait < 70, "astım az sayıda karakterde doğuştan (%d/400)" % with_trait)
	var c3 := _make(89)
	var r := _rng(89)
	var starts: int = 0
	for i in 200:
		if not HealthSystem.roll(c3, 86400.0, T0 + i * 86400.0, r).is_empty():
			starts += 1
		HealthSystem.state(c3)["conditions"] = []
	_check(starts > 5 and starts < 120, "hastalık her gün değil, ara sıra (%d/200 gün)" % starts)


func t_medicine_flow() -> void:
	var c := _make(90)
	var r := _rng(90)
	var d: Dictionary = c.to_dict()
	_check(d.has("health_state") and CharacterData.DATA_VERSION == 6, "sağlık kayda yazılıyor (v6)")
	d.erase("health_state")
	var m := CharacterData.from_dict(d)
	_check(m.health_state.has("traits"), "eski kayda doğuştan yatkınlık atandı")
	HealthSystem.start(c, "scrape", T0, r)
	_check(HealthSystem.helps(c, "item_bandage") and not HealthSystem.helps(c, "item_inhaler"), "yara bandı sıyrığa iyi gelir")



# ---------------------------------------------------------------- Paket 3: rüyalar, öz değerlendirme, veda

func t_dreams() -> void:
	var c := _make(91)
	var r := _rng(91)
	MemorySystem.add(c, "activity", "watch_tv", 0.5, 0.6, T0 - 3600.0)
	var kinds: Dictionary = {}
	for i in 60:
		var d: Dictionary = DreamWriter.generate(c, r, T0 + i * 86400.0)
		kinds[str(d["kind"])] = true
		if i == 0:
			_check(str(d["text"]).length() > 10, "rüya metni var")
	_check(kinds.size() >= 3, "farklı rüya türleri (%d)" % kinds.size())
	_check(kinds.has("recurring"), "tekrar eden rüya görülebiliyor")
	_check(c.dreams.size() <= 40, "rüya günlüğü sınırlı")
	var c2 := _make(92)
	c2.emotions["anxiety"] = 0.95
	var nightmares: int = 0
	for i in 30:
		if str(DreamWriter.generate(c2, r, T0 + i * 86400.0, true)["kind"]) in ["nightmare", "recurring"]:
			nightmares += 1
	_check(nightmares >= 8, "kaygı ve fırtına kâbusu artırıyor (%d/30)" % nightmares)
	var no_future: bool = true
	for d in c.dreams + c2.dreams:
		if str(d["text"]).find("olacak") >= 0:
			no_future = false
	_check(no_future, "rüyalar geleceği haber vermiyor")


func t_dream_from_sleep() -> void:
	var c := _make(93)
	var sim := SimEngine.new(c, 93)
	sim.start_activity("sleep")
	c.activity_remaining = 1.0
	var approach: float = float(PConfig.simulation()["behavior"]["approach_sec"])
	for i in int(approach) + 5:
		sim.tick(1.0, T0 + float(i))
	_check(c.dreams.size() == 1, "uykudan sonra bir rüya")
	_check(DreamWriter.dreamt_today(c, T0 + 10.0), "aynı gece ikinci rüya yok")
	var c2 := _make(94)
	var sim2 := SimEngine.new(c2, 94)
	var summary: Dictionary = sim2.catch_up(20.0 * 3600.0, T0 + 20.0 * 3600.0)
	_check(not summary.get("dream", {}).is_empty() or c2.dreams.size() > 0 or not summary.get("top_activities", []).has("sleep"), "yokken uyuduysa rüya gördü")


func t_personality_drift_and_reflection() -> void:
	var c := _make(95)
	var r := _rng(95)
	Reflection.drift(c)
	var before: float = float(c.personality["curiosity"])
	c.habits["read_book"] = float(c.habits.get("read_book", 0.0)) + 20.0
	var ch: Dictionary = Reflection.drift(c)
	_check(float(c.personality["curiosity"]) > before, "çok kitap okumak merakı artırdı")
	var cap: float = float(DreamWriter.cfg()["drift"]["max_per_day"])
	_check(absf(float(ch.get("curiosity", 0.0))) <= cap + 0.0001, "günlük değişim sınırlı")
	_check(Reflection.maybe_reflect(c, T0, r).is_empty(), "ilk çağrı yalnızca anlık görüntü alır")
	c.habits["read_book"] = float(c.habits["read_book"]) + 6.0
	c.personality["curiosity"] = float(c.personality["curiosity"]) + 0.1
	for i in 4:
		MemorySystem.add(c, "player_refused", "watch_tv", -0.1, 0.3, T0 + 100.0 + i)
	var page: Dictionary = Reflection.maybe_reflect(c, T0 + 3.0 * 86400.0, r)
	_check(not page.is_empty() and str(page["kind"]) == "reflection", "öz değerlendirme sayfası yazıldı")
	var text: String = str(page.get("text", ""))
	_check(text.find("merak") >= 0, "kişilik değişimini fark etti")
	_check(text.find("kitap okumak") >= 0, "en çok yaptığını yazdı")
	_check(text.find("hayır") >= 0, "reddettiği önerileri düşündü")


func t_life_end_not_sudden() -> void:
	var c := _make(96)
	var r := _rng(96)
	c.start_at_age(79.5, T0)
	c.age_years(T0)
	var t: float = T0
	var ev: String = ""
	var hours: int = 0
	while ev != "final_started" and hours < 24 * 60:
		ev = LifeEnd.tick(c, 3600.0, t, r)
		t += 3600.0
		hours += 1
	_check(ev == "final_started", "yaşlılıkta son dönem başladı")
	var ended_early: bool = false
	for i in 72:
		if LifeEnd.tick(c, 3600.0, t + i * 3600.0, r) == "ended":
			ended_early = true
	_check(not ended_early, "oyuncu haberi görmeden yaşam sona ermiyor")
	LifeEnd.mark_notice_shown(c)
	var since: float = float(c.life_end["since"])
	var end_t: float = 0.0
	for i in 24 * 30:
		var tt: float = t + 72.0 * 3600.0 + i * 3600.0
		if LifeEnd.tick(c, 3600.0, tt, r) == "ended":
			end_t = tt
			break
	_check(end_t > 0.0, "son dönem sonunda sona erdi")
	_check(end_t - since >= float(LifeEnd.cfg()["final_min_hours"]) * 3600.0, "son dönem en az 24 saat sürdü")
	var sim := SimEngine.new(c, 96)
	var acts_before: int = sim.activities_finished
	sim.tick(100.0, end_t + 10.0)
	_check(sim.activities_finished == acts_before and LifeEnd.has_ended(c), "veda sonrası simülasyon durdu")


func t_life_end_paused_and_young() -> void:
	var c := _make(97)
	var r := _rng(97)
	var any: bool = false
	for i in 24 * 30:
		if LifeEnd.tick(c, 3600.0, T0 + i * 3600.0, r) != "":
			any = true
	_check(not any, "25 yaşında son dönem yok")
	var e := _make(98)
	e.setup_mode("timeless", {"life_days": 30, "start_age": 79.0}, T0)
	e.set_aging_paused(true, T0)
	for i in 24 * 30:
		if LifeEnd.tick(e, 3600.0, T0 + i * 3600.0, r) != "":
			any = true
	_check(not any, "yaşlanma durdurulunca risk yok")
	var g := _make(99)
	g.start_at_age(78.0, T0)
	g.age_years(T0)
	for n in ["hunger", "energy", "hygiene", "health"]:
		g.needs[n] = 95.0
	var good: float = LifeEnd.care_factor(g)
	for n in ["hunger", "energy", "hygiene", "health"]:
		g.needs[n] = 20.0
	_check(LifeEnd.care_factor(g) > good, "iyi bakım riski azaltıyor")
	_check(LifeEnd.hazard_per_day(70.0) < LifeEnd.hazard_per_day(79.0), "risk yaşla artıyor")


func t_pet_farewell() -> void:
	var c := _make(100)
	var r := _rng(100)
	var p: Dictionary = PetSim.adopt(c, "fish", "Blup", T0, r)
	var life: float = float(p["life_days"]) * 86400.0
	var t: float = T0 + life + 10.0
	var gone: Array = []
	var steps: int = 0
	while gone.is_empty() and steps < 24 * 40:
		gone = LifeEnd.tick_pets(c, 3600.0, t, r)
		t += 3600.0
		steps += 1
	_check(not gone.is_empty() and c.pets.is_empty(), "ömrünü tamamlayan balık veda etti")
	_check(c.pet_memorial.size() == 1 and str(c.pet_memorial[0]["name"]) == "Blup", "anısı korunuyor")
	_check(steps * 3600.0 >= float(LifeEnd.cfg()["pets"]["final_min_hours"]) * 3600.0, "hayvanın vedası da ani değil")
	var c2 := _make(101)
	PetSim.adopt(c2, "cat", "Pamuk", T0, r)
	_check(LifeEnd.tick_pets(c2, 3600.0 * 24.0, T0 + 86400.0, r).is_empty(), "genç hayvan ayrılmaz")


func t_life_archive() -> void:
	LifeArchive.archive_dir = "user://test_archive"
	var c := _make(102)
	var r := _rng(102)
	PetSim.adopt(c, "dog", "Karamel", T0, r)
	c.habits["read_book"] = 30.0
	c.habits["garden_play"] = 12.0
	c.life_end = {"phase": "ended", "ended_at": T0 + 1000.0}
	var e: Dictionary = LifeArchive.build_entry(c, T0 + 1000.0, "museum")
	var bio: String = " ".join(e["biography"])
	_check(bio.find("Test") >= 0 and bio.find("kitap okumak") >= 0, "biyografi verilerden yazıldı")
	_check(bio.find("Karamel") >= 0, "can dostu biyografide")
	_check(str(e["choice"]) == "museum" and bio.find("Müze") >= 0, "anma seçimi kaydedildi")
	_check(LifeArchive.save(e), "arşive yazıldı")
	_check(LifeArchive.save(e), "aynı hayat ikinci kez yazılınca eskisi korunur")
	var listed: Array = LifeArchive.list()
	_check(listed.size() >= 2, "arşiv listeleniyor")
	SaveManager.save(3, c, T0)
	LifeArchive.retire_slot(3, T0 + 5.0)
	_check(not SaveManager.slot_exists(3), "yuva yeni hayat için boşaldı")
	_check(FileAccess.file_exists(SaveManager.slot_path(3, ".retired_%d" % int(T0 + 5.0))), "eski kayıt silinmedi, kenara alındı")



# ---------------------------------------------------------------- Paket 4: sosyal hayat

func _social_char(seed_value: int, age: float, mode: String = "classic") -> CharacterData:
	var c := _make(seed_value)
	c.mode = mode
	c.start_at_age(age, T0)
	c.age_years(T0)
	Social.generate_cast(c, T0, _rng(seed_value))
	return c


## Hafta sonu öğle saati (kimse okulda/işte değil): T0'dan sonraki ilk cumartesi 12:00 civarı.
func _weekend_noon() -> float:
	var t: float = T0
	for i in 14 * 24:
		var d: Dictionary = LifeClock.local_datetime(t)
		if int(d["weekday"]) == 6 and int(d["hour"]) == 12:
			return t
		t += 3600.0
	return T0


func t_social_cast() -> void:
	var c := _social_char(110, 10.0)
	_check(c.npcs.size() == 7, "mahallede 7 kişi")
	var peers: int = 0
	for npc in c.npcs:
		if str(npc["role"]) == "peer":
			peers += 1
			if peers == 1:
				_check(absf(Social.age_of(c, npc) - 10.0) <= 1.6, "yaşıt yaşı yakın")
	_check(peers == 4, "4 yaşıt")
	var n0: int = c.npcs.size()
	Social.generate_cast(c, T0, _rng(1))
	_check(c.npcs.size() == n0, "mahalle bir kez oluşturuluyor")
	var d: Dictionary = c.to_dict()
	var back := CharacterData.from_dict(d)
	_check(back.npcs.size() == 7 and CharacterData.DATA_VERSION >= 7, "mahalle kayda yazılıyor")


func t_social_two_sided() -> void:
	var c := _social_char(111, 25.0)
	var r := _rng(111)
	var t: float = _weekend_noon()
	var npc: Dictionary = c.npcs[0]
	var seen: Dictionary = {}
	for i in 80:
		var res: Dictionary = Social.interact(c, str(npc["id"]), "meet", t + i * 60.0, r)
		seen[str(res["result"])] = true
		if Social.has_role(c, npc, "rival"):
			Social.set_role(c, npc, "rival", false)
	_check(seen.has("accepted"), "NPC buluşmayı kabul edebiliyor")
	_check(seen.has("declined") or seen.has("argument"), "NPC bazen istemiyor ya da tartışma çıkıyor")
	var mine: float = float(Social.dims(c, npc)["affection"])
	var theirs: float = float(npc["view"]["affection"])
	_check(mine > 0.1 and theirs > 0.1, "iki tarafın bakışı da değişti")
	var npc2: Dictionary = c.npcs[1]
	for i in 30:
		Social._argument(c, npc2, t)
	_check(Social.role_of(c, npc2) == "rival", "sık tartışma küslüğe dönüştü")
	_check(Social.blocked_reason(c, npc2, "meet") == "rival", "küsken buluşulmuyor")
	_check(Social.blocked_reason(c, npc2, "apologize") == "", "barışmayı denemek mümkün")


func t_social_romance_adults_only() -> void:
	var kid := _social_char(112, 12.0)
	for npc in kid.npcs:
		if str(npc["role"]) == "peer":
			_check(Social.blocked_reason(kid, npc, "confess") == "not_adult", "çocukken romantik teklif yok")
			_check(Social.blocked_reason(kid, npc, "date") == "not_adult", "çocukken randevu yok")
	var teen := _social_char(113, 17.0)
	var ok_teen: bool = true
	for npc in teen.npcs:
		if Social.romance_ok(teen, npc):
			ok_teen = false
	_check(ok_teen, "17 yaşında hiçbir romantik ilişki açılmıyor")
	var adult := _social_char(114, 26.0)
	var peer: Dictionary = {}
	for npc in adult.npcs:
		if str(npc["role"]) == "peer":
			peer = npc
	_check(Social.romance_ok(adult, peer), "iki yetişkin arasında romantik ilişki mümkün")
	var elder: Dictionary = {}
	for npc in adult.npcs:
		if str(npc["role"]) == "elder_neighbor":
			elder = npc
	_check(not Social.romance_ok(adult, elder), "yaş farkı büyükse romantik seçenek yok")
	var r := _rng(114)
	var t: float = _weekend_noon()
	var res: Dictionary = Social.interact(adult, str(peer["id"]), "confess", t, r)
	_check(str(res["result"]) == "declined", "NPC henüz hazır değilken teklifi geri çeviriyor")
	peer["view"]["affection"] = 0.9
	peer["view"]["romantic_attraction"] = 0.9
	var got: bool = false
	for i in 10:
		if str(Social.interact(adult, str(peer["id"]), "confess", t + i, r)["result"]) == "accepted":
			got = true
			break
	_check(got and Social.role_of(adult, peer) == "partner", "karşılıklı sevgide sevgili oldular")


func t_social_move_in() -> void:
	var c := _social_char(115, 28.0, "classic")
	var peer: Dictionary = {}
	for npc in c.npcs:
		if str(npc["role"]) == "peer":
			peer = npc
	Social.set_role(c, peer, "partner", true)
	_check(Social.blocked_reason(c, peer, "move_in") == "mode", "Klasik Yaşam'da birlikte yaşama yok")
	var t := _social_char(116, 28.0, "together")
	var p2: Dictionary = {}
	for npc in t.npcs:
		if str(npc["role"]) == "peer":
			p2 = npc
	_check(Social.blocked_reason(t, p2, "move_in") == "not_close", "yakın değilken teklif edilemez")
	Social.set_role(t, p2, "partner", true)
	p2["view"]["affection"] = 0.95
	p2["view"]["closeness"] = 0.95
	p2["view"]["trust"] = 0.9
	var r := _rng(116)
	var got: bool = false
	for i in 10:
		if str(Social.interact(t, str(p2["id"]), "move_in", _weekend_noon() + i, r)["result"]) == "accepted":
			got = true
			break
	_check(got and str(Social.housemate(t).get("id", "")) == str(p2["id"]), "birlikte yaşamaya başladılar")
	_check(ActivityDB.is_eligible(t, "together_tv"), "ev arkadaşıyla film izlenebilir")
	for i in 20:
		Social.tick(t, 700.0, _weekend_noon() + 3600.0 + i * 700.0, r)
	_check(Social.housemate_room(t) != "" or str(Social.state(t).get("hm_activity", "")) == "at_work", "ev arkadaşı evde kendi işini yapıyor")


func t_social_daily() -> void:
	var c := _social_char(117, 30.0)
	var r := _rng(117)
	var npc: Dictionary = c.npcs[0]
	Relationship.add(Social.rel(c, npc), "closeness", 0.5)
	var before: float = float(Social.dims(c, npc)["closeness"])
	var msgs: int = 0
	var news: int = 0
	for day in 20:
		for ev in Social.daily(c, T0 + (day + 4) * 86400.0, r):
			if str(ev["event"]) == "message":
				msgs += 1
			else:
				news += 1
	_check(float(Social.dims(c, npc)["closeness"]) < before, "görüşülmeyince yakınlık azaldı")
	_check(msgs > 0, "NPC'ler kendiliğinden mesaj atıyor (%d)" % msgs)
	_check(news > 3, "mahalle haberleri oluşuyor (%d)" % news)
	_check(Social.daily(c, T0 + 23.0 * 86400.0, r).is_empty(), "aynı gün ikinci kez işlenmiyor")
	var sim := SimEngine.new(c, 117)
	var n0: int = Social.state(c)["news"].size()
	sim.catch_up(4.0 * 86400.0, T0 + 40.0 * 86400.0)
	_check(Social.state(c)["news"].size() >= n0, "sen yokken de mahalle yaşıyor")


func t_social_autonomous() -> void:
	var c := _social_char(118, 20.0)
	_check(not ActivityDB.is_eligible(c, "call_friend"), "arkadaşı yokken arkadaşını aramaz")
	var npc: Dictionary = c.npcs[0]
	Relationship.add(Social.rel(c, npc), "affection", 0.5)
	Relationship.add(Social.rel(c, npc), "closeness", 0.5)
	_check(ActivityDB.is_eligible(c, "call_friend"), "arkadaşı varken arayabilir")
	var res: Dictionary = Social.on_character_activity(c, "call_friend", _weekend_noon(), _rng(118))
	_check(res.has("result"), "karakterin kendi araması sonuçlandı (%s)" % str(res.get("result", "")))
	_check(not ActivityDB.is_eligible(c, "together_dinner"), "ev arkadaşı yokken birlikte yemek yok")
	var baby := _social_char(119, 1.0)
	_check(Social.blocked_reason(baby, baby.npcs[0], "call") == "too_young", "bebek telefon edemez")
