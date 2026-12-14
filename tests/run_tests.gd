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
		if room != "" and not ids.has(room):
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
