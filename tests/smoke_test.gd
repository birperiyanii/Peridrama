extends Node
## Duman testi: oyunun GERÇEK sahnelerini başsız (headless) çalıştırır:
## giriş → mod seçimi → karakter oluşturma (3 mod) → ana ekran, 5 oda, eşyalar, dokunma,
## görünüm modları, günlük / albüm / ayarlar → çevrimdışı dönüş ve "Sen yokken".
## Betik hataları günlükten yakalanır (CI "SCRIPT ERROR" arar); her şey bitince "SMOKE OK" yazar.
## Çalıştırma: godot --headless --path . res://tests/smoke_test.tscn
## Kullanıcının kendi kayıtlarına dokunmaz (ayrı kayıt klasörü kullanır).

const VIEW_MODES: Array[String] = ["2d", "2.5d", "3d", "auto"]


func _ready() -> void:
	_run.call_deferred()


func _clean(slot: int) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var p: String = SaveManager.slot_path(slot, suffix)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _run() -> void:
	SaveManager.save_dir = "user://smoke_saves"
	for i in range(1, 4):
		_clean(i)
	var previous_mode: String = PSettings.view_mode_setting()

	print("smoke: giriş, modlar, oluşturma")
	var menu: Node = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _wait(0.4)
	menu.call("show_modes")
	await _wait(0.4)
	for m in ["classic", "dream_child", "timeless"]:
		menu.call("open_create", m)
		await _wait(0.4)
	menu.queue_free()
	await _wait(0.1)

	print("smoke: üç mod ile yeni yaşam")
	if not GameState.new_game(2, "Evlat", {}, {}, "dream_child", {"life_days": 60, "origin": "adopted", "start_age": 5.0}):
		_fail("Hayalimdeki Çocuk başlatılamadı")
		return
	GameState.stop()
	if not GameState.new_game(3, "Zaman", {}, {}, "timeless", {"life_days": 30, "start_age": 25.0}):
		_fail("Zamansız Yaşam başlatılamadı")
		return
	GameState.stop()
	if not GameState.new_game(1, "Duman", {"skin_color": "#e0aa7e", "hair_color": "#4a3123"}, {"extraversion": 0.5}, "classic", {"life_days": 30}):
		_fail("Klasik Yaşam başlatılamadı")
		return
	GameState.set_time_scale(600.0)

	var home: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home)
	await _wait(0.6)
	for room in RoomActivity.room_ids():
		home.call("set_room", room, true)
		print("smoke: oda ", room)
		await _wait(0.4)
		for a in RoomActivity.room(room).get("actions", []):
			var result: String = str(home.call("suggest", str(a["activity"]), str(a["item"])))
			print("smoke:   ", a["activity"], " -> ", result)
			await _wait(0.15)
	home.call("_on_character_tapped")
	home.call("_on_item_hover", "item_soap")
	print("smoke: ekonomi")
	GameState.give_reward({"gold": 20, "silver": 500}, "test")
	for item in ["item_cake", "decor_clock", "acc_glasses", "shirt_mint", "pattern_star"]:
		print("smoke:   al ", item, " -> ", GameState.buy(item))
	print("smoke:   giy -> ", GameState.wear("acc_glasses"), " ", GameState.wear("shirt_mint"))
	print("smoke:   dekor -> ", Inventory.place_decor(GameState.character, "decor_clock", "living"))
	home.call("set_room", "kitchen", false)
	await _wait(0.3)
	print("smoke:   yemek -> ", home.call("offer_food", "item_apple"))
	print("smoke: evcil hayvanlar")
	home.call("open_panel", "shelter")
	await _wait(0.4)
	home.call("close_overlay")
	await _wait(0.15)
	var ch: CharacterData = GameState.character
	print("smoke:   sahiplen -> ", not GameState.adopt_pet("cat", "Pamuk").is_empty(), " ", not GameState.adopt_pet("fish", "").is_empty())
	ch.pets[0]["room"] = "living"
	home.call("set_room", "living", false)
	await _wait(0.4)
	var pid: String = str(ch.pets[0]["id"])
	var fid: String = str(ch.pets[1]["id"])
	home.call("_on_pet_tapped", pid)
	home.call("_on_pet_tapped", fid)
	Inventory.add(ch, "pet_kibble", 2)
	Inventory.add(ch, "pet_flakes", 2)
	ch.pets[0]["needs"]["hunger"] = 30.0
	home.call("_on_pet_item_dropped", pid, "pet_kibble")
	print("smoke:   bakım -> ", GameState.pet_play(pid), " ", GameState.pet_clean(pid, "brush"), " ",
		GameState.pet_clean(fid, "clean"), " ", GameState.pet_feed(fid, "pet_flakes"), " ", GameState.pet_touch(fid))
	home.call("open_panel", "pets")
	await _wait(0.5)
	home.call("close_overlay")
	await _wait(0.15)
	ch.stray = {"checked": "smoke", "species": "dog", "trust": 1.0, "appeared": 0.0, "last_fed": Time.get_unix_time_from_system(), "fed_day": ""}
	home.call("set_room", "garden", false)
	await _wait(0.4)
	home.call("_on_pet_tapped", "stray")
	await _wait(0.4)
	home.call("close_overlay")
	await _wait(0.15)
	ch.stray = {"checked": "smoke"}
	print("smoke: oyunlar")
	home.call("open_panel", "games")
	await _wait(0.4)
	home.call("close_overlay")
	await _wait(0.15)
	print("smoke:   birlikte oyun teklifi -> ", home.call("start_minigame", "fruit_catch"))
	await _wait(0.3)
	var pending: Variant = home.get("_game")
	if pending != null:
		pending.call("close")
		await _wait(0.2)
		pending.call("close")
		await _wait(0.2)
	for gid in ["fruit_catch", "bubble_pop", "memory_cards", "season_fest"]:
		var g := MiniGameScreen.new(gid, gid != "memory_cards")
		home.add_child(g)
		await _wait(2.6)
		if g.game is CatchGame:
			(g.game as CatchGame).move_basket_to(100.0)
		elif g.game is BubbleGame:
			(g.game as BubbleGame).pop_at(Vector2(360, 600))
		elif g.game is MemoryGame:
			(g.game as MemoryGame).flip(0)
			(g.game as MemoryGame).flip(1)
		await _wait(1.0)
		g.close()
		await _wait(0.3)
		print("smoke:   oyun ", gid, " sonuç=", g.is_showing_result(), " ödül=", g.last_reward)
		g.close()
		await _wait(0.2)
	for p3 in ["achievements", "collection"]:
		home.call("open_panel", p3)
		print("smoke: pencere ", p3)
		await _wait(0.4)
		home.call("close_overlay")
		await _wait(0.15)
	print("smoke: sağlık")
	var now0: float = Time.get_unix_time_from_system()
	HealthSystem.start(ch, "cold", now0, GameState.sim.rng)
	home.call("set_room", "living", false)
	await _wait(0.4)
	Inventory.add(ch, "item_syrup", 2)
	Inventory.add(ch, "item_tea", 1)
	home.call("open_panel", "doctor")
	await _wait(0.5)
	home.call("close_overlay")
	await _wait(0.15)
	print("smoke:   ilaç -> ", GameState.give_medicine("item_syrup"), " ", GameState.give_medicine("item_bandage"))
	GameState.sim.start_activity("idle")
	print("smoke:   doktor -> ", GameState.visit_doctor(false), " ", GameState.visit_doctor(false))
	await _wait(0.5)
	home.call("open_panel", "shop_pharmacy")
	await _wait(0.4)
	home.call("close_overlay")
	await _wait(0.15)
	GameState.sim.start_activity("idle")
	HealthSystem.state(ch)["conditions"] = []
	print("smoke: rüya ve günlük")
	var dream: Dictionary = DreamWriter.generate(ch, GameState.sim.rng, now0)
	GameState.dream_added.emit(dream)
	home.call("open_panel", "journal")
	await _wait(0.4)
	var jp: Variant = home.get("_overlay")
	if jp != null:
		jp.call("show_mode", "dreams")
	await _wait(0.4)
	home.call("close_overlay")
	await _wait(0.15)
	for p2 in ["phone", "wardrobe", "inventory", "wallet", "calendar", "shop_market", "shop_furniture", "shop_clothes"]:
		home.call("open_panel", p2)
		print("smoke: pencere ", p2)
		await _wait(0.35)
		home.call("close_overlay")
		await _wait(0.15)
	for wk in ["rain", "snow", "storm", "sunny"]:
		GameState.debug_weather_override = wk
		GameState.refresh_world()
		home.call("set_room", "garden", false)
		await _wait(0.3)
	GameState.debug_weather_override = ""
	for mode in VIEW_MODES:
		PSettings.set_view_mode_setting(mode)
		home.call("set_room", "living", false)
		print("smoke: görünüm ", mode, " -> ", PSettings.resolved_view_mode())
		await _wait(0.6)
	PSettings.set_view_mode_setting("2d")
	home.call("set_room", "living", false)
	for panel in ["journal", "album", "settings"]:
		home.call("open_panel", panel)
		print("smoke: pencere ", panel)
		await _wait(0.5)
		home.call("close_overlay")
		await _wait(0.2)
	await _wait(1.0)
	home.queue_free()
	await _wait(0.1)
	GameState.stop()

	print("smoke: son günler ve veda (yuva 2)")
	LifeArchive.archive_dir = "user://smoke_archive"
	if not GameState.continue_game(2):
		_fail("yuva 2 açılamadı")
		return
	var old: CharacterData = GameState.character
	old.start_at_age(79.5, Time.get_unix_time_from_system())
	LifeEnd.start_final(old, Time.get_unix_time_from_system())
	var home4: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home4)
	await _wait(0.6)
	home4.call("close_overlay")
	await _wait(0.2)
	print("smoke:   haber görüldü -> ", bool(old.life_end.get("notice_shown", false)))
	old.life_end["phase"] = "ended"
	old.life_end["ended_at"] = Time.get_unix_time_from_system()
	home4.call("_on_life_phase", "ended")
	await _wait(0.5)
	var fw: Node = home4.get_node_or_null("Farewell")
	print("smoke:   veda ekranı -> ", fw != null, " arşive yaz -> ", fw.call("choose", "museum") if fw != null else false)
	await _wait(0.3)
	home4.queue_free()
	await _wait(0.1)
	GameState.stop()
	print("smoke:   arşivde -> ", LifeArchive.list().size(), " yuva boş -> ", not SaveManager.slot_exists(2))
	var menu2: Node = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu2)
	await _wait(0.3)
	menu2.call("open_archive")
	await _wait(0.4)
	menu2.queue_free()
	await _wait(0.1)

	print("smoke: çevrimdışı dönüş (5 saat)")
	var saved: CharacterData = SaveManager.load_slot(1)
	if saved == null:
		_fail("kayıt okunamadı")
		return
	SaveManager.save(1, saved, Time.get_unix_time_from_system() - 5.0 * 3600.0)
	if not GameState.continue_game(1):
		_fail("kayıttan devam edilemedi")
		return
	if GameState.offline_summary.is_empty():
		_fail("çevrimdışı özet üretilmedi")
		return
	var home2: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home2)
	await _wait(1.0)
	home2.queue_free()
	await _wait(0.1)
	GameState.stop()

	print("smoke: Zamansız Yaşam ayarları")
	if not GameState.continue_game(3):
		_fail("Zamansız Yaşam kaydı açılamadı")
		return
	if not GameState.set_aging_paused(true) or not GameState.change_life_length(90.0):
		_fail("Zamansız Yaşam ayarları çalışmadı")
		return
	var home3: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home3)
	await _wait(0.3)
	home3.call("open_panel", "settings")
	await _wait(0.5)
	home3.call("close_overlay")
	await _wait(0.15)
	print("smoke: mahalle ve sosyal hayat")
	var adult: CharacterData = GameState.character
	print("smoke:   mahalle -> ", adult.npcs.size(), " kişi")
	var friend: Dictionary = adult.npcs[0]
	Relationship.add(Social.rel(adult, friend), "affection", 0.6)
	Relationship.add(Social.rel(adult, friend), "closeness", 0.6)
	home3.call("open_panel", "contacts")
	await _wait(0.4)
	var cp: Variant = home3.get("_overlay")
	if cp != null:
		cp.call("show_person", str(friend["id"]))
		await _wait(0.3)
	home3.call("close_overlay")
	await _wait(0.15)
	for kind in ["call", "invite", "meet", "date", "confess"]:
		GameState.sim.start_activity("idle")
		print("smoke:   ", kind, " -> ", GameState.social_interact(str(friend["id"]), kind).get("result", ""))
	Social.daily(adult, Time.get_unix_time_from_system() + 86400.0, GameState.sim.rng)
	home3.call("open_panel", "messages")
	await _wait(0.4)
	home3.call("close_overlay")
	await _wait(0.15)
	Social.state(adult)["visitor"] = {"id": str(friend["id"]), "until": Time.get_unix_time_from_system() + 600.0}
	GameState.sim.start_activity("idle")
	home3.call("set_room", "living", false)
	await _wait(0.4)
	home3.call("_on_companion_tapped", str(friend["id"]))
	Social.state(adult)["visitor"] = {}
	Social.state(adult)["housemate"] = str(friend["id"])
	Social.set_role(adult, friend, "housemate", true)
	Social.tick(adult, 2000.0, Time.get_unix_time_from_system(), GameState.sim.rng)
	await _wait(0.4)
	print("smoke:   ev arkadaşı odası -> ", Social.housemate_room(adult))
	home3.queue_free()
	await _wait(0.1)
	GameState.stop()

	PSettings.set_view_mode_setting(previous_mode)
	print("SMOKE OK")
	get_tree().quit(0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _fail(message: String) -> void:
	printerr("SMOKE FAIL: ", message)
	get_tree().quit(1)
