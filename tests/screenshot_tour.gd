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
	home.call("_on_character_tapped")
	await _shot("oturma-odasi", 0.4)

	GameState.sim.start_activity("eat_snack")
	home.call("set_room", "kitchen", false)
	await _shot("mutfak-yemek", 0.6)

	GameState.sim.start_activity("freshen_up")
	home.call("set_room", "bathroom", false)
	home.call("_on_item_hover", "item_soap")
	home.call("_on_item_hover", "item_soap")
	await _shot("banyo-kopuk", 0.3)

	GameState.sim.start_activity("garden_play")
	home.call("set_room", "garden", false)
	await _shot("bahce", 0.6)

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

	# 3) Sen yokken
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
