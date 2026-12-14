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
signal health_changed(event: Dictionary)
signal dream_added(dream: Dictionary)
signal life_phase(kind: String)          # "final_started" | "ended"
signal pet_passed(pet: Dictionary)
signal social_changed(event: Dictionary)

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
	var cast_rng := RandomNumberGenerator.new()
	cast_rng.seed = int(now) ^ hash(character.id)
	Social.generate_cast(character, now, cast_rng)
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
	if character.npcs.is_empty():
		var cast_rng := RandomNumberGenerator.new()
		cast_rng.seed = hash(character.id)
		Social.generate_cast(character, Time.get_unix_time_from_system(), cast_rng)
	_start(p_slot)
	var now: float = Time.get_unix_time_from_system()
	var elapsed: float = maxf(0.0, now - character.last_saved_unix)
	_finish_doctor_visit()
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
	sim.health_event.connect(_on_health_event)
	sim.dream_added.connect(func(d: Dictionary) -> void: dream_added.emit(d))
	sim.life_event.connect(func(kind: String) -> void:
		life_phase.emit(kind)
		save_now())
	sim.social_event.connect(func(ev: Dictionary) -> void: social_changed.emit(ev))
	sim.pet_passed.connect(func(p: Dictionary) -> void:
		pet_passed.emit(p)
		pets_changed.emit()
		save_now())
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
		var sick: Dictionary = HealthSystem.on_eat(character, item_id, now(), sim.rng)
		if not sick.is_empty():
			health_changed.emit({"event": "start", "id": sick["id"]})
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
	if id == "visit_doctor":
		_finish_doctor_visit()


# ---------------------------------------------------------------- sosyal hayat

const SOCIAL_ACTIVITY: Dictionary = {"call": "talk_phone", "meet": "hang_out", "date": "date_out", "invite": "host_friend"}


## Oyuncunun önerdiği sosyal etkileşim. İki taraf da karar verir: önce karakter (öneri sistemiyle,
## ya da teklif için kendi duygularıyla), sonra NPC. Dönüş: {result, line, who}
##   result: "accepted" | "refused" (karakter istemedi) | "busy" | "declined" (NPC istemedi) |
##           "argument" | "blocked" (+ reason) | "postponed" | "undecided"
func social_interact(npc_id: String, kind: String) -> Dictionary:
	if character == null:
		return {}
	var npc: Dictionary = Social.find(character, npc_id)
	if npc.is_empty():
		return {"result": "blocked", "reason": "unknown"}
	var why: String = Social.blocked_reason(character, npc, kind)
	if why != "":
		return {"result": "blocked", "reason": why}
	if RoomActivity.is_outside(character.current_activity):
		return {"result": "blocked", "reason": "away"}
	var d: Dictionary = Social.dims(character, npc)
	if SOCIAL_ACTIVITY.has(kind):
		var own: String = sim.suggest(str(SOCIAL_ACTIVITY[kind]), now())
		if own != "accepted":
			return {"result": "refused" if own == "refused" else own, "who": "self"}
	else:
		# Teklifler için karakterin kendi duyguları yeterli mi?
		var feel: float = 0.0
		match kind:
			"confess":
				feel = float(d.get("affection", 0.0)) + float(d.get("romantic_attraction", 0.0))
			"move_in":
				feel = float(d.get("affection", 0.0)) + float(d.get("closeness", 0.0))
			"apologize":
				feel = 1.0 - float(d.get("resentment", 0.0)) + 0.3 * float(character.personality.get("warmth", 0.0))
		if feel < 0.8:
			return {"result": "refused", "who": "self"}
	var res: Dictionary = Social.interact(character, npc_id, kind, now(), sim.rng)
	var r: String = str(res.get("result", ""))
	if SOCIAL_ACTIVITY.has(kind) and r != "accepted":
		sim.start_activity("idle")
	social_changed.emit(res)
	_check_achievements()
	save_now()
	return res


## Misafire ya da ev arkadaşına dokunmak: kısa sohbet.
func chat_with(npc_id: String) -> String:
	if character == null:
		return ""
	var npc: Dictionary = Social.find(character, npc_id)
	if npc.is_empty():
		return ""
	Relationship.add(Social.rel(character, npc), "familiarity", 0.01)
	Relationship.add({"dims": npc["view"]}, "affection", 0.005)
	NeedsSystem.apply_effects(character, {"social": 3})
	npc["last_contact"] = now()
	var lines: Array = Social.cfg().get("lines", {}).get("visit_chat", [""])
	return "%s: %s" % [str(npc["name"]), str(lines[sim.rng.randi() % lines.size()])]


func mark_messages_read() -> void:
	if character == null:
		return
	for m in Social.state(character).get("messages", []):
		m["read"] = true


# ---------------------------------------------------------------- yaşamın sonu

## Oyuncu "son günler" haberini gördü. Bundan önce yaşam sona ermez.
func mark_final_notice_seen() -> void:
	if character != null and LifeEnd.is_final(character) and not bool(character.life_end.get("notice_shown", false)):
		LifeEnd.mark_notice_shown(character)
		save_now()


## Veda: hayat Yaşam Arşivi'ne yazılır, kayıt yuvası (silinmeden) yeni hayat için boşaltılır.
## choice: "grave" (bahçeye defnet) | "museum" (müzede ölümsüzleştir)
func finish_life(choice: String) -> Dictionary:
	if character == null or not LifeEnd.has_ended(character):
		return {}
	var entry: Dictionary = LifeArchive.build_entry(character, now(), choice)
	if not LifeArchive.save(entry):
		return {}
	save_now()
	LifeArchive.retire_slot(slot, now())
	running = false
	sim = null
	character = null
	return entry


func _on_health_event(ev: Dictionary) -> void:
	health_changed.emit(ev)
	save_now()


# ---------------------------------------------------------------- sağlık

## İlaç vermek bir öneridir: karakter kabul edebilir; çocuk acı ilacı reddedebilir.
## "accepted" | "refused" | "refused_taste" | "postponed" | "undecided" | "empty" | "not_sick" |
## "not_for_age" | "no_effect"
func give_medicine(item_id: String) -> String:
	if character == null:
		return ""
	if Inventory.count(character, item_id) <= 0:
		return "empty"
	if not HealthSystem.is_sick(character):
		return "not_sick"
	if not ItemDB.age_ok(item_id, character.age_cache):
		return "not_for_age"
	if not HealthSystem.helps(character, item_id):
		return "no_effect"
	var taste: String = str(ItemDB.get_def(item_id).get("taste", ""))
	if character.age_cache < 10.0 and taste.begins_with("bitter"):
		var patience: float = float(character.personality.get("patience", 0.0))
		if sim.rng.randf() < 0.35 * (1.0 - 0.5 * patience) * (0.6 if taste == "bitter_sweet" else 1.0):
			return "refused_taste"
	var r: String = sim.suggest("take_medicine", now())
	if r == "accepted":
		Inventory.take(character, item_id)
		HealthSystem.treat(character, item_id)
		Progress.bump(character, "medicine")
		wallet_changed.emit()
		health_changed.emit({"event": "treated", "id": item_id})
		save_now()
	return r


## Doktora gitmek: muayene (ücretli) ya da sağlık ocağı (ücretsiz, günde bir kez).
## Hasta değilse kısa bir kontrol yapılır, ücret alınmaz.
## "ok" | "healthy" | "busy" | "no_money" | "clinic_used"
func visit_doctor(paid: bool) -> String:
	if character == null:
		return ""
	if RoomActivity.is_outside(character.current_activity):
		return "busy"
	if not HealthSystem.is_sick(character):
		return "healthy"
	var st: Dictionary = HealthSystem.state(character)
	var today: String = LifeClock.local_date_key(now())
	if paid:
		var cost: Dictionary = HealthSystem.cfg().get("outside_cost", {}).get("doctor", {"silver": 40})
		if not Wallet.spend(character, cost):
			return "no_money"
		wallet_changed.emit()
	else:
		if str(st.get("clinic_day", "")) == today:
			return "clinic_used"
		st["clinic_day"] = today
	st["pending_visit"] = "doctor" if paid else "clinic"
	sim.start_activity("visit_doctor")
	save_now()
	return "ok"


func _finish_doctor_visit() -> void:
	if character == null:
		return
	var st: Dictionary = HealthSystem.state(character)
	if not st.has("pending_visit"):
		return
	var kind: String = str(st["pending_visit"])
	st.erase("pending_visit")
	HealthSystem.treat(character, kind)
	Progress.bump(character, "doctor_visits")
	health_changed.emit({"event": "treated", "id": kind})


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
