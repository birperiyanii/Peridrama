extends Node
## Oyun durumu (autoload). Aktif karakteri ve simülasyon motorunu tutar,
## otomatik kayıt ve çevrimdışı zaman hesabını yönetir.

signal activity_started(activity_id: String)
signal activity_finished(activity_id: String)
signal memory_added(memory: Dictionary)
signal journal_added(entry: Dictionary)
signal desire_created(desire: Dictionary)
signal game_saved(slot: int)
signal wallet_changed
signal reward_given(amounts: Dictionary, reason: String)
signal stage_changed(stage: String)
signal achievement_unlocked(achievement: Dictionary)
signal pets_changed

var character: CharacterData = null
var sim: SimEngine = null
var slot: int = 1
var running: bool = false
var offline_summary: Dictionary = {}
var time_scale: float = 1.0
## Yalnızca ekran görüntüsü testleri için: >= 0 ise ekranda gösterilen saat budur.
var debug_hour_override: float = -1.0
## Yalnızca ekran görüntüsü testleri için: boş değilse hava durumu bu olur (ör. "rain").
var debug_weather_override: String = ""

var _autosave_timer: float = 0.0
var _world_timer: float = 0.0
var _last_touch_reward: float = -INF
var weather: Dictionary = {}
var rainbow_until: float = 0.0
var _last_weather_kind: String = ""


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
	var shirt: String = str(character.appearance.get("shirt", ""))
	if shirt != "" and not character.wardrobe.has(shirt):
		character.wardrobe.append(shirt)
	_start(p_slot)
	offline_summary = {}
	sim.write_first_entry(now)
	Rewards.daily_gift(character, now)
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
	var gift: Dictionary = Rewards.daily_gift(character, now)
	if not gift.is_empty():
		offline_summary["gift"] = gift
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
	sim.activity_finished.connect(_on_activity_finished)
	running = true
	_autosave_timer = 0.0
	_last_weather_kind = ""
	rainbow_until = 0.0
	_update_world(true)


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
	var result: String = sim.suggest(activity_id, now())
	if result == "accepted":
		Progress.bump(character, "accepted")
		give_reward(Rewards.amounts("accepted"), "accepted")
	return result


## Oyuncunun verdiği yiyecek: kabul edilirse envanterden 1 tane düşer, ek etkileri uygulanır.
func offer_food(item_id: String) -> String:
	if sim == null or character == null:
		return ""
	if Inventory.count(character, item_id) <= 0:
		return "empty"
	var activity: String = str(ItemDB.get_def(item_id).get("activity", "eat_snack"))
	var result: String = suggest(activity)
	if result == "accepted":
		Inventory.take(character, item_id)
		NeedsSystem.apply_effects(character, ItemDB.get_def(item_id).get("bonus", {}))
		Progress.collect(character, "foods", item_id)
		wallet_changed.emit()
	return result


func touch() -> String:
	if sim == null:
		return ""
	var r: String = sim.touch(now())
	if r == "happy":
		Progress.bump(character, "touches")
	var cool: float = float(Rewards.cfg().get("touch", {}).get("cooldown_sec", 45))
	if r == "happy" and now() - _last_touch_reward > cool:
		_last_touch_reward = now()
		give_reward(Rewards.amounts("touch"), "touch")
	return r


func give_reward(amounts: Dictionary, reason: String) -> void:
	if character == null or amounts.is_empty():
		return
	Wallet.add(character, amounts)
	reward_given.emit(amounts, reason)
	wallet_changed.emit()


func buy(item_id: String) -> String:
	if character == null:
		return "unknown"
	var r: String = Shop.buy(character, item_id)
	if r == "ok":
		wallet_changed.emit()
		save_now()
	return r


## Gardırop: karakter kıyafeti kabul edebilir ya da (özellikle bağımsız bir genç) reddedebilir.
func wear(item_id: String) -> String:
	if character == null:
		return ""
	var def: Dictionary = ItemDB.get_def(item_id)
	var slot: String = str(def.get("slot", ""))
	if slot == "" or not character.wardrobe.has(item_id):
		return "not_owned"
	var key: String = {"shirt": "shirt", "pattern": "pattern", "accessory": "accessory"}[slot]
	var current: String = str(character.appearance.get(key, ""))
	if current == item_id:
		item_id = "" if slot != "shirt" else item_id
	var stage: String = character.stage(now())
	var independence: float = float(character.personality.get("independence", 0.0))
	if stage == "teen" and independence > 0.3 and randf() < 0.3:
		return "refused"
	character.appearance[key] = item_id
	save_now()
	return "accepted"


func set_hair_style(style: String) -> void:
	if character != null:
		character.appearance["hair_style"] = style
		save_now()


func exchange(from: String) -> bool:
	if character == null:
		return false
	var ok: bool = Wallet.exchange(character, from)
	if ok:
		wallet_changed.emit()
		save_now()
	return ok


func _update_world(_force: bool = false) -> void:
	weather = Weather.at(now())
	if debug_weather_override != "":
		weather["kind"] = debug_weather_override
		weather["label"] = str(PConfig.load_json(Weather.PATH).get("labels", {}).get(debug_weather_override, ""))
	var kind: String = str(weather.get("kind", "sunny"))
	UtilityAI.weather = kind
	# Nadir olay: yağmur ya da fırtına dinince yarım saat gökkuşağı.
	if (_last_weather_kind == "rain" or _last_weather_kind == "storm") and (kind == "sunny" or kind == "cloudy"):
		rainbow_until = now() + 1800.0
	_last_weather_kind = kind
	if character == null:
		return
	Progress.collect(character, "weather", kind)
	if rainbow_active():
		if Progress.collect(character, "weather", "rainbow") or int(character.stats.get("rainbow", 0)) == 0:
			Progress.bump(character, "rainbow")
	if kind == "storm" and RoomActivity.is_sleeping(character.current_activity) and int(character.stats.get("storm_sleep", 0)) == 0:
		Progress.bump(character, "storm_sleep")
	if PetSim.daily_stray(character, now(), sim.rng):
		pets_changed.emit()
	var st: String = character.stage(now())
	if character.last_stage == "":
		character.last_stage = st
	elif st != character.last_stage:
		character.last_stage = st
		sim.mark_stage_change(st, now())
		give_reward(Rewards.amounts("new_stage"), "stage")
		stage_changed.emit(st)
		save_now()
	_check_achievements()


func rainbow_active() -> bool:
	return now() < rainbow_until


func _check_achievements() -> void:
	if character == null:
		return
	for a in Achievements.check(character, now()):
		give_reward(a.get("reward", {}), "achievement")
		achievement_unlocked.emit(a)
		save_now()


func _on_activity_finished(id: String) -> void:
	if id == "garden_play" and str(weather.get("kind", "")) == "snow":
		Progress.bump(character, "snow_play")


## Oyuncu bir odaya baktı (Ev Turu başarımı).
func visit_room(room: String) -> void:
	if character != null:
		Progress.collect(character, "rooms", room)


# ---------------------------------------------------------------- evcil hayvanlar

func adopt_pet(species: String, pet_name: String) -> Dictionary:
	if character == null:
		return {}
	var p: Dictionary = PetSim.adopt(character, species, pet_name, now(), sim.rng)
	if not p.is_empty():
		give_reward(Rewards.amounts("pet_adopt"), "pet")
		pets_changed.emit()
		save_now()
		_check_achievements()
	return p


func pet_touch(pet_id: String) -> String:
	var p: Dictionary = PetSim.find(character, pet_id) if character != null else {}
	if p.is_empty():
		return ""
	return PetSim.touch(character, p, now(), sim.rng)


func pet_feed(pet_id: String, item_id: String) -> String:
	var p: Dictionary = PetSim.find(character, pet_id) if character != null else {}
	if p.is_empty():
		return ""
	var r: String = PetSim.feed(character, p, item_id, now(), sim.rng)
	if r == "accepted":
		wallet_changed.emit()
	return r


func pet_play(pet_id: String) -> String:
	var p: Dictionary = PetSim.find(character, pet_id) if character != null else {}
	if p.is_empty():
		return ""
	return PetSim.play(character, p, now(), sim.rng)


func pet_clean(pet_id: String, kind: String) -> String:
	var p: Dictionary = PetSim.find(character, pet_id) if character != null else {}
	if p.is_empty():
		return ""
	return PetSim.clean(character, p, kind, sim.rng)


func feed_stray(item_id: String) -> String:
	if character == null:
		return ""
	var r: String = PetSim.feed_stray(character, item_id, now())
	if r == "fed" or r == "ready":
		wallet_changed.emit()
		save_now()
	return r


func adopt_stray(pet_name: String) -> Dictionary:
	if character == null:
		return {}
	var p: Dictionary = PetSim.adopt_stray(character, pet_name, now(), sim.rng)
	if not p.is_empty():
		pets_changed.emit()
		save_now()
		_check_achievements()
	return p


# ---------------------------------------------------------------- mini oyunlar

## Birlikte oyun teklifi: karakter kabul edebilir ya da etmeyebilir.
func ask_to_play() -> String:
	if character == null:
		return ""
	var r: String = MiniGames.ask_character(character, sim, now())
	if r == "accepted":
		Progress.bump(character, "accepted")
	return r


## Oyun bitti: skor kaydedilir, ödül verilir, karakterin duygusu ve oyuncuyla bağı etkilenir.
func finish_minigame(game_id: String, score: int, together: bool) -> Dictionary:
	if character == null:
		return {}
	var reward: Dictionary = MiniGames.record(character, game_id, score, now())
	var new_best: bool = bool(reward.get("new_best", false))
	reward.erase("new_best")
	var m: Dictionary = MiniGames.apply_to_character(character, game_id, score, together, now())
	memory_added.emit(m)
	give_reward(reward, "minigame")
	_check_achievements()
	save_now()
	reward["new_best"] = new_best
	return reward


func refresh_world() -> void:
	_update_world()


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
	_world_timer += delta
	if _world_timer >= 5.0:
		_world_timer = 0.0
		_update_world()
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
