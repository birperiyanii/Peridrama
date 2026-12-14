extends Node
## Ekran görüntüsü turu: oyunun gerçek ekranlarını sırayla açıp PNG kaydeder.
## CI'da sanal ekran (Xvfb) + OpenGL ile çalışır; görüntüler "ekran-goruntuleri" dalına yüklenir.
## Çalıştırma: godot --path . --rendering-driver opengl3 res://tests/screenshot_tour.tscn
## Kullanıcının kayıtlarına dokunmaz.

const OUT := "user://shots"
const SIZE := Vector2i(720, 1280)

var _n: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().size = SIZE
	get_window().content_scale_size = SIZE
	DirAccess.make_dir_recursive_absolute(OUT)
	SaveManager.save_dir = "user://shot_saves"
	for i in range(1, 4):
		for suffix in ["", ".bak", ".tmp"]:
			var p: String = SaveManager.slot_path(i, suffix)
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
	PSettings.set_view_mode_setting("2d")

	# 1) Giriş, mod seçimi, oluşturma
	var menu: Node = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _shot("giris")
	menu.call("show_modes")
	await _shot("mod-secimi")
	menu.call("open_create", "dream_child")
	await _shot("karakter-olusturma")
	menu.queue_free()

	# 2) Ana ekran ve odalar
	GameState.new_game(1, "Peri", {"skin_color": "#f6d5b8", "hair_color": "#4a3123"}, {"curiosity": 0.6}, "classic", {"life_days": 30})
	GameState.debug_hour_override = 11.0
	var c: CharacterData = GameState.character
	c.needs["social"] = 28.0
	c.needs["hygiene"] = 52.0
	var home: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home)
	await _wait(0.8)
	GameState.sim.start_activity("idle")
	home.call("set_room", "living", false)
	home.call("_on_character_tapped")
	await _shot("oturma-odasi", 0.4)

	GameState.give_reward({"gold": 30, "silver": 800}, "test")
	for item in ["decor_clock", "decor_teddy", "decor_plant", "acc_glasses", "shirt_sky", "pattern_star"]:
		GameState.buy(item)
	Inventory.place_decor(c, "decor_clock", "living")
	Inventory.place_decor(c, "decor_teddy", "living")
	Inventory.place_decor(c, "decor_plant", "living")
	home.call("open_panel", "phone")
	await _shot("telefon", 0.5)
	home.call("close_overlay")
	home.call("open_panel", "shop_clothes")
	await _shot("magaza-giyim", 0.5)
	home.call("close_overlay")
	home.call("open_panel", "wardrobe")
	await _shot("gardirop", 0.5)
	home.call("close_overlay")
	GameState.wear("shirt_sky")
	GameState.wear("pattern_star")
	GameState.wear("acc_glasses")
	home.call("set_room", "living", false)
	await _shot("oturma-odasi-dekor-kiyafet", 0.6)
	home.call("open_panel", "calendar")
	await _shot("takvim", 0.5)
	home.call("close_overlay")
	home.call("open_panel", "inventory")
	await _shot("envanter", 0.5)
	home.call("close_overlay")

	# Evcil hayvanlar
	home.call("open_panel", "shelter")
	await _shot("barinak", 0.6)
	home.call("close_overlay")
	var cat: Dictionary = GameState.adopt_pet("cat", "Pamuk")
	var bird: Dictionary = GameState.adopt_pet("bird", "Limon")
	cat["born"] = GameState.now() - 6.0 * 86400.0
	cat["room"] = "living"
	cat["activity"] = "idle"
	cat["left"] = 9999.0
	bird["activity"] = "sing"
	bird["left"] = 9999.0
	GameState.sim.start_activity("pet_cuddle")
	home.call("set_room", "living", false)
	await _wait(0.5)
	home.call("_on_pet_tapped", str(cat["id"]))
	await _shot("oturma-odasi-kedi-kus", 0.5)
	home.call("open_panel", "pets")
	await _shot("evcil-hayvanlar", 0.6)
	home.call("close_overlay")
	var grid_root := _species_sheet()
	await _shot("hayvan-turleri", 0.6)
	grid_root.queue_free()
	c.stray = {"checked": "tour", "species": "dog", "trust": 0.34, "appeared": 0.0, "last_fed": GameState.now(), "fed_day": ""}
	Inventory.add(c, "pet_kibble", 3)
	GameState.sim.start_activity("water_plants")
	home.call("set_room", "garden", false)
	await _wait(0.5)
	home.call("_on_pet_tapped", "stray")
	await _shot("bahce-sokak-kopegi", 0.5)
	c.stray = {"checked": "tour"}

	# Mini oyunlar
	GameState.sim.start_activity("idle")
	home.call("set_room", "living", false)
	home.call("open_panel", "games")
	await _shot("oyunlar", 0.6)
	home.call("close_overlay")
	var g1 := MiniGameScreen.new("fruit_catch", true)
	home.add_child(g1)
	await _wait(3.4)
	(g1.game as CatchGame).move_basket_to(300.0)
	await _shot("oyun-meyve-yakala", 0.5)
	g1.close()
	await _shot("oyun-sonuc", 0.6)
	g1.close()
	var g2 := MiniGameScreen.new("bubble_pop", true)
	home.add_child(g2)
	await _shot("oyun-baloncuk", 4.0)
	g2.close()
	g2.close()
	var g3 := MiniGameScreen.new("memory_cards", false)
	home.add_child(g3)
	await _wait(2.4)
	var mg := g3.game as MemoryGame
	var first: String = str(mg.deck.cards[0])
	for i in range(1, mg.deck.cards.size()):
		if str(mg.deck.cards[i]) == first:
			mg.flip(0)
			mg.flip(i)
			break
	await _wait(0.4)
	mg.flip(2)
	await _shot("oyun-hafiza", 0.4)
	g3.close()
	g3.close()
	var g4 := MiniGameScreen.new("season_fest", true)
	home.add_child(g4)
	await _shot("oyun-mevsim-senligi", 3.6)
	g4.close()
	g4.close()

	# Rozetler, koleksiyon, gökkuşağı
	c.stats["touches"] = 50
	Progress.collect(c, "weather", "rain")
	Progress.collect(c, "foods", "item_apple")
	GameState.refresh_world()
	home.call("open_panel", "achievements")
	await _shot("rozetler", 0.6)
	home.call("close_overlay")
	home.call("open_panel", "collection")
	await _shot("koleksiyon", 0.6)
	home.call("close_overlay")
	GameState.rainbow_until = GameState.now() + 600.0
	GameState.sim.start_activity("garden_play")
	home.call("set_room", "garden", false)
	await _shot("bahce-gokkusagi", 0.8)
	GameState.rainbow_until = 0.0

	# Sağlık
	GameState.sim.start_activity("idle")
	HealthSystem.start(c, "cold", GameState.now(), GameState.sim.rng)
	home.call("set_room", "living", false)
	await _wait(0.4)
	home.call("_show_strongest_desire")
	await _shot("hasta-soguk-alginligi", 0.4)
	Inventory.add(c, "item_syrup", 2)
	Inventory.add(c, "item_tea", 1)
	home.call("open_panel", "doctor")
	await _shot("doktor", 0.6)
	home.call("close_overlay")
	home.call("open_panel", "shop_pharmacy")
	await _shot("eczane", 0.6)
	home.call("close_overlay")
	GameState.visit_doctor(false)
	home.call("set_room", "living", false)
	await _shot("doktorda", 0.6)
	HealthSystem.state(c)["conditions"] = []
	HealthSystem.state(c).erase("pending_visit")
	GameState.sim.start_activity("idle")

	# Rüyalar ve öz değerlendirme
	MemorySystem.add(c, "activity", "garden_play", 0.6, 0.7, GameState.now() - 3600.0)
	for i in 3:
		DreamWriter.generate(c, GameState.sim.rng, GameState.now() - (3 - i) * 86400.0)
	home.call("open_panel", "journal")
	await _wait(0.3)
	var jp: Variant = home.get("_overlay")
	if jp != null:
		jp.call("show_mode", "dreams")
	await _shot("ruya-gunlugu", 0.5)
	home.call("close_overlay")
	c.personality_log = {"snapshot": c.personality.duplicate(), "last_reflect": GameState.now() - 3.0 * 86400.0, "habits_snap": {}}
	c.personality["curiosity"] = float(c.personality["curiosity"]) + 0.08
	c.habits["play_toys"] = float(c.habits.get("play_toys", 0.0)) + 5.0
	var page: Dictionary = Reflection.maybe_reflect(c, GameState.now(), GameState.sim.rng)
	if not page.is_empty():
		GameState.sim.call("_push_journal", page, GameState.now())
	home.call("open_panel", "journal")
	await _shot("kendime-dair", 0.6)
	home.call("close_overlay")

	GameState.sim.start_activity("eat_snack")
	home.call("set_room", "kitchen", false)
	await _shot("mutfak-yemek", 0.6)

	GameState.sim.start_activity("freshen_up")
	home.call("set_room", "bathroom", false)
	home.call("_on_item_hover", "item_soap")
	home.call("_on_item_hover", "item_soap")
	await _shot("banyo-kopuk", 0.3)

	GameState.sim.start_activity("garden_play")
	GameState.debug_weather_override = "rain"
	GameState.refresh_world()
	home.call("set_room", "garden", false)
	await _shot("bahce-yagmur", 0.8)
	GameState.debug_weather_override = "snow"
	GameState.refresh_world()
	await _shot("bahce-kar", 0.8)
	GameState.debug_weather_override = ""
	GameState.refresh_world()

	GameState.debug_hour_override = 23.0
	GameState.sim.start_activity("sleep")
	home.call("set_room", "bedroom", false)
	await _shot("yatak-odasi-gece", 0.6)

	home.call("set_room", "living", false)
	await _shot("karakter-baska-odada", 0.6)

	GameState.debug_hour_override = 11.0
	GameState.sim.start_activity("idle")
	home.call("set_room", "living", false)
	home.call("open_panel", "journal")
	await _shot("gunluk", 0.5)
	home.call("close_overlay")
	home.call("open_panel", "album")
	await _shot("album", 0.5)
	home.call("close_overlay")
	home.call("open_panel", "settings")
	await _shot("ayarlar", 0.5)
	home.call("close_overlay")

	PSettings.set_view_mode_setting("2.5d")
	home.call("set_room", "living", false)
	await _shot("oturma-odasi-2-5d", 0.8)
	PSettings.set_view_mode_setting("3d")
	home.call("set_room", "living", false)
	await _shot("oturma-odasi-3d", 0.8)
	PSettings.set_view_mode_setting("2d")
	home.queue_free()
	GameState.stop()

	# 3) Yaşa göre görünüş: bebek ve yaşlı
	GameState.new_game(2, "Minik", {"skin_color": "#e0aa7e", "hair_color": "#2b1d18", "shirt": "shirt_sun"}, {}, "dream_child", {"life_days": 30})
	var home_b: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home_b)
	GameState.sim.start_activity("play_toys")
	await _shot("bebek", 1.0)
	home_b.queue_free()
	GameState.stop()
	await _wait(0.1)
	# Birlikte Yaşam: yetişkin karakter, mahalle, ev arkadaşı (yuva 2 kenara alınıp yeniden kullanılır)
	LifeArchive.retire_slot(2, GameState.now())
	GameState.new_game(2, "Deniz", {"skin_color": "#e0aa7e", "hair_color": "#2b1d18", "hair_style": "curly", "shirt": "shirt_mint"}, {"extraversion": 0.6}, "together", {"life_days": 30, "start_age": 26.0})
	var dz: CharacterData = GameState.character
	var mate: Dictionary = {}
	for npc in dz.npcs:
		if str(npc["role"]) == "peer":
			mate = npc
			break
	for k in ["affection", "closeness", "trust", "romantic_attraction"]:
		Relationship.add(Social.rel(dz, mate), k, 0.7)
		mate["view"][k] = 0.75
	var other: Dictionary = dz.npcs[1] if str(dz.npcs[0]["id"]) == str(mate["id"]) else dz.npcs[0]
	Relationship.add(Social.rel(dz, other), "affection", 0.4)
	Relationship.add(Social.rel(dz, other), "closeness", 0.4)
	for d in 4:
		Social.daily(dz, GameState.now() - (4 - d) * 86400.0, GameState.sim.rng)
	var home_t: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home_t)
	await _wait(0.6)
	home_t.call("open_panel", "contacts")
	await _shot("rehber", 0.6)
	var cpanel: Variant = home_t.get("_overlay")
	if cpanel != null:
		cpanel.call("show_person", str(mate["id"]))
	await _shot("rehber-kisi", 0.5)
	home_t.call("close_overlay")
	home_t.call("open_panel", "messages")
	await _shot("mesajlar", 0.5)
	var mpanel: Variant = home_t.get("_overlay")
	if mpanel != null:
		mpanel.call("show_tab", "news")
	await _shot("mahalle-haberleri", 0.4)
	home_t.call("close_overlay")
	Social.set_role(dz, mate, "partner", true)
	Social.set_role(dz, mate, "housemate", true)
	Social.state(dz)["housemate"] = str(mate["id"])
	Social.state(dz)["hm_activity"] = "relax_sofa"
	Social.state(dz)["hm_left"] = 9999.0
	GameState.sim.start_activity("together_tv")
	home_t.call("set_room", "living", false)
	await _wait(0.5)
	home_t.call("_on_companion_tapped", str(mate["id"]))
	await _shot("birlikte-yasam", 0.5)
	GameState.sim.start_activity("meet_friend")
	home_t.call("set_room", "living", false)
	await _shot("arkadasiyla-disarida", 0.6)
	home_t.queue_free()
	GameState.stop()
	GameState.new_game(3, "Nine", {"skin_color": "#f6d5b8", "hair_color": "#4a3123", "hair_style": "bun", "shirt": "shirt_lavender"}, {}, "timeless", {"life_days": 30, "start_age": 72.0})
	var home_e: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home_e)
	GameState.sim.start_activity("read_book")
	home_e.call("set_room", "bedroom", false)
	await _shot("yasli", 1.0)
	home_e.queue_free()
	await _wait(0.1)
	# Son günler, veda ve Yaşam Arşivi (yuva 3)
	LifeArchive.archive_dir = "user://shot_archive"
	var nine: CharacterData = GameState.character
	nine.set_aging_paused(false, GameState.now())
	nine.start_at_age(79.6, GameState.now())
	LifeEnd.start_final(nine, GameState.now())
	var home_f: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home_f)
	await _shot("son-gunler", 1.0)
	home_f.call("close_overlay")
	nine.life_end["phase"] = "ended"
	nine.life_end["ended_at"] = GameState.now()
	home_f.call("_on_life_phase", "ended")
	await _shot("veda", 0.8)
	var fw: Node = home_f.get_node_or_null("Farewell")
	if fw != null:
		fw.call("choose", "museum")
	await _shot("veda-muze", 0.5)
	home_f.queue_free()
	GameState.stop()
	var menu3: Node = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu3)
	await _wait(0.4)
	menu3.call("open_archive")
	await _shot("yasam-arsivi", 0.6)
	var ap: Node = menu3.get_child(menu3.get_child_count() - 1)
	if ap is ArchivePanel:
		(ap as ArchivePanel).show_entry(0)
	await _shot("yasam-arsivi-hayat", 0.6)
	menu3.queue_free()

	# 4) Sen yokken
	var saved: CharacterData = SaveManager.load_slot(1)
	SaveManager.save(1, saved, Time.get_unix_time_from_system() - 6.0 * 3600.0)
	GameState.continue_game(1)
	GameState.debug_hour_override = 11.0
	var home2: Node = load("res://scenes/main/home.tscn").instantiate()
	add_child(home2)
	await _shot("sen-yokken", 1.0)
	home2.queue_free()
	GameState.stop()
	print("SHOTS OK ", _n)
	get_tree().quit(0)


## Altı türün yan yana çizimi (barınaktaki görünüşleriyle).
func _species_sheet() -> Control:
	var root := ColorRect.new()
	root.color = Color("fff1e0")
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var title := UiStyle.title("Peridrama dostları", 54)
	title.position = Vector2(0, 40)
	title.size = Vector2(720, 80)
	root.add_child(title)
	var i: int = 0
	for sp in PetSim.species_ids():
		var col: int = i % 2
		var row: int = i / 2
		var holder := Control.new()
		holder.position = Vector2(30 + col * 340, 150 + row * 370)
		holder.size = Vector2(320, 350)
		root.add_child(holder)
		var bg := Panel.new()
		bg.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 30, 4, 4))
		bg.size = holder.size
		holder.add_child(bg)
		var pv := PetView.new({"id": "sheet_" + str(sp), "species": str(sp), "activity": "play" if i % 3 == 0 else "idle",
			"needs": {"hunger": 80.0, "energy": 80.0, "hygiene": 80.0, "fun": 80.0, "affection": 80.0}})
		pv.interactive = false
		holder.add_child(pv)
		var k: float = 0.82 if PetSim.habitat({"species": str(sp)}) != "floor" else 0.92
		pv.scale = Vector2(k, k)
		pv.position = Vector2(160, 300) - Vector2(150, 300) if PetSim.habitat({"species": str(sp)}) == "floor" else Vector2(160, 300) - Vector2(120, 340)
		var l := UiStyle.label(PetSim.species_label(str(sp)), 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 304)
		l.size = Vector2(320, 40)
		holder.add_child(l)
		i += 1
	return root


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String, settle: float = 0.6) -> void:
	await _wait(settle)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	_n += 1
	var path: String = "%s/%02d-%s.png" % [OUT, _n, name]
	var err: int = img.save_png(path)
	print("shot: ", path, " ", img.get_size(), " err=", err)
