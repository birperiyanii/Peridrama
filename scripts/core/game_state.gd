extends Node
## Oyun durumu (autoload). Aktif karakteri ve simülasyon motorunu tutar,
## otomatik kayıt ve çevrimdışı zaman hesabını yönetir.

signal activity_started(activity_id: String)
signal activity_finished(activity_id: String)
signal memory_added(memory: Dictionary)
signal journal_added(entry: Dictionary)
signal desire_created(desire: Dictionary)
signal game_saved(slot: int)

var character: CharacterData = null
var sim: SimEngine = null
var slot: int = 1
var running: bool = false
var offline_summary: Dictionary = {}
var time_scale: float = 1.0
## Yalnızca ekran görüntüsü testleri için: >= 0 ise ekranda gösterilen saat budur.
var debug_hour_override: float = -1.0

var _autosave_timer: float = 0.0


## Yeni yaşam. mode: modes.json'daki kimlik; options: life_days, origin, start_age.
func new_game(
	p_slot: int,
	p_name: String,
	appearance: Dictionary,
	tendencies: Dictionary,
	mode: String = "classic",
	options: Dictionary = {}
) -> bool:
	# Dolu bir yuvanın üzerine yazılmaz.
	if SaveManager.slot_exists(p_slot):
		return false
	var now: float = Time.get_unix_time_from_system()
	character = CharacterData.create_new(p_name, appearance, tendencies, now, int(now) ^ hash(p_name))
	character.setup_mode(mode, options, now)
	_start(p_slot)
	offline_summary = {}
	return save_now()


func continue_game(p_slot: int) -> bool:
	var loaded: CharacterData = SaveManager.load_slot(p_slot)
	if loaded == null:
		return false
	character = loaded
	_start(p_slot)
	var now: float = Time.get_unix_time_from_system()
	var elapsed: float = maxf(0.0, now - character.last_saved_unix)
	offline_summary = sim.catch_up(elapsed, now)
	save_now()
	return true


func _start(p_slot: int) -> void:
	slot = p_slot
	sim = SimEngine.new(character, 0)
	sim.time_scale = time_scale
	sim.activity_started.connect(func(id: String) -> void: activity_started.emit(id))
	sim.activity_finished.connect(func(id: String) -> void: activity_finished.emit(id))
	sim.memory_added.connect(func(m: Dictionary) -> void: memory_added.emit(m))
	sim.journal_added.connect(func(e: Dictionary) -> void: journal_added.emit(e))
	sim.desire_created.connect(func(d: Dictionary) -> void: desire_created.emit(d))
	running = true
	_autosave_timer = 0.0


func now() -> float:
	return Time.get_unix_time_from_system()


## Ekranda kullanılan yerel saat (0..24).
func display_hour() -> float:
	if debug_hour_override >= 0.0:
		return debug_hour_override
	return LifeClock.local_hour(now())


func suggest(activity_id: String) -> String:
	if sim == null:
		return ""
	return sim.suggest(activity_id, now())


func touch() -> String:
	if sim == null:
		return ""
	return sim.touch(now())


func set_time_scale(value: float) -> void:
	time_scale = value
	if sim != null:
		sim.time_scale = value


func set_aging_paused(paused: bool) -> bool:
	if character == null:
		return false
	var ok: bool = character.set_aging_paused(paused, now())
	if ok:
		save_now()
	return ok


func change_life_length(days: float) -> bool:
	if character == null:
		return false
	var ok: bool = character.change_life_length(days, now())
	if ok:
		save_now()
	return ok


func stop() -> void:
	if running:
		save_now()
	running = false
	sim = null
	character = null


func save_now() -> bool:
	if character == null:
		return false
	var ok: bool = SaveManager.save(slot, character, now())
	if ok:
		game_saved.emit(slot)
	return ok


func _process(delta: float) -> void:
	if not running or sim == null:
		return
	sim.tick(delta, now())
	_autosave_timer += delta
	if _autosave_timer >= float(PConfig.simulation()["autosave_interval_sec"]):
		_autosave_timer = 0.0
		save_now()


func _notification(what: int) -> void:
	# Uygulama arka plana alınırken / kapatılırken kayıt.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if running:
			save_now()
