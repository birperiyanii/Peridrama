extends Node
## Duman testi: oyunun GERÇEK sahnelerini başsız (headless) çalıştırır:
## ana menü → yeni yaşam → oturma odası (2D, 2.5D, 3D, otomatik) → öneri, günlük, anılar,
## kaydet → çevrimdışı dönüş ve "Sen yokken" penceresi.
## Betik hataları günlükten yakalanır (CI "SCRIPT ERROR" arar); her şey bitince "SMOKE OK" yazar.
## Çalıştırma: godot --headless --path . res://tests/smoke_test.tscn
## Kullanıcının kendi kayıtlarına dokunmaz (ayrı kayıt klasörü kullanır).

const MODES: Array[String] = ["2d", "2.5d", "3d", "auto"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveManager.save_dir = "user://smoke_saves"
	for suffix in ["", ".bak", ".tmp"]:
		var p: String = SaveManager.slot_path(1, suffix)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var previous_mode: String = PSettings.view_mode_setting()

	print("smoke: ana menü")
	var menu: Node = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _wait(0.5)
	menu.queue_free()
	await _wait(0.1)

	print("smoke: yeni yaşam")
	if not GameState.new_game(1, "Duman", {"skin_color": "#e0aa7e", "hair_color": "#4a3123"}, {"extraversion": 0.5}):
		_fail("yeni yaşam başlatılamadı")
		return
	GameState.set_time_scale(600.0)

	var room: Node = load("res://scenes/rooms/living_room.tscn").instantiate()
	add_child(room)
	await _wait(0.5)
	for mode in MODES:
		PSettings.set_view_mode_setting(mode)
		room.call("_rebuild_view")
		print("smoke: görünüm ", mode, " -> ", PSettings.resolved_view_mode())
		await _wait(1.0)
	room.call("_cycle_view_mode")
	await _wait(0.3)
	print("smoke: etkileşimler")
	room.call("_on_suggest_chosen", 0)
	room.call("_on_journal_pressed")
	room.call("_on_memories_pressed")
	room.call("_on_main_menu_chosen", 0)
	room.call("_on_main_menu_chosen", 1)
	await _wait(1.0)
	room.queue_free()
	await _wait(0.1)
	GameState.stop()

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
	var room2: Node = load("res://scenes/rooms/living_room.tscn").instantiate()
	add_child(room2)
	await _wait(1.0)
	room2.queue_free()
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
