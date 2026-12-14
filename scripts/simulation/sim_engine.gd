class_name SimEngine
extends RefCounted
## Karakter simülasyonunun yürütücüsü. Autoload'lara bağımlı değildir (test edilebilir);
## olaylar sinyallerle dışarı verilir, GameState bunları dinler.
##
## Her tick: ihtiyaç -> duygu -> istek -> (Utility AI seçimi) -> Behavior Tree yürütme.
## Çevrimdışı geçen süre catch_up() ile kontrollü adımlarla hesaplanır.
## time_scale yalnızca geliştirme/test hızıdır (ihtiyaç ve aktivite hızı); saat, tarih ve
## yaş gerçek zamanla ilerler.

signal activity_started(activity_id: String)
signal activity_finished(activity_id: String)
signal memory_added(memory: Dictionary)
signal journal_added(entry: Dictionary)
signal desire_created(desire: Dictionary)
signal suggestion_resolved(activity_id: String, result: String)
signal health_event(event: Dictionary)
signal dream_added(dream: Dictionary)
signal life_event(kind: String)        # "final_started" | "ended"
signal pet_passed(pet: Dictionary)
signal social_event(event: Dictionary)

var c: CharacterData
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var time_scale: float = 1.0
var activities_finished: int = 0

var _tree: BTNode = null
var _start_urgency: float = 0.0
var _day_check_timer: float = 0.0
var _now: float = 0.0
var _touch_times: Array = []
var _last_touch_memory: float = -INF


func _init(p_character: CharacterData, seed_value: int = 0) -> void:
	c = p_character
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value


func tick(real_dt: float, now_unix: float) -> void:
	_now = now_unix
	if LifeEnd.has_ended(c):
		return
	var dt: float = real_dt * time_scale
	NeedsSystem.tick(c, dt, false)
	EmotionSystem.update(c, dt)
	var created: Dictionary = DesireSystem.tick(c, rng, dt, now_unix)
	if not created.is_empty():
		desire_created.emit(created)
	_decay_annoyance(dt)
	_behave(dt, now_unix)
	PetSim.tick(c, dt, now_unix, rng)
	for gone in LifeEnd.tick_pets(c, dt, now_unix, rng):
		_on_pet_passed(gone, now_unix)
	for ev in HealthSystem.tick(c, dt, now_unix, rng):
		health_event.emit(ev)
	var le: String = LifeEnd.tick(c, dt, now_unix, rng)
	if le != "":
		_on_life_event(le, now_unix)
	Social.tick(c, dt, now_unix, rng)
	_day_check_timer += real_dt
	if _day_check_timer >= 10.0:
		_day_check_timer = 0.0
		c.age_years(now_unix)
		_check_day_roll(now_unix)
		_write_journal_if_due(now_unix, "day", true)


# ---------------------------------------------------------------- davranış

func _behave(dt: float, now_unix: float) -> void:
	if c.current_activity == "":
		_choose_and_start(now_unix)
	if _tree == null:
		_build_tree()
	var status: int = _tree.tick({}, dt)
	if status != BTNode.RUNNING:
		_tree = null
		c.current_activity = ""


func _choose_and_start(now_unix: float) -> void:
	var pick: Dictionary = UtilityAI.choose(c, rng, LifeClock.local_hour(now_unix), now_unix)
	start_activity(str(pick["activity"]))


func start_activity(id: String) -> void:
	var def: Dictionary = ActivityDB.get_def(id)
	if def.is_empty():
		push_error("Bilinmeyen aktivite: %s" % id)
		return
	c.current_activity = id
	c.activity_total = float(def["duration_sec"])
	c.activity_remaining = c.activity_total
	_tree = null
	_start_urgency = ActivityDB.driver_urgency(c, id)
	activity_started.emit(id)


func _build_tree() -> void:
	var seq := BTSequence.new()
	seq.add(BTWait.new(float(PConfig.simulation()["behavior"]["approach_sec"])))
	seq.add(BTAction.new(_bt_perform))
	seq.add(BTAction.new(_bt_finish))
	_tree = seq


func _bt_perform(_ctx: Dictionary, dt: float) -> int:
	var def: Dictionary = ActivityDB.get_def(c.current_activity)
	if def.is_empty() or c.activity_total <= 0.0:
		return BTNode.FAILURE
	var step: float = minf(dt, c.activity_remaining)
	var fraction: float = step / c.activity_total
	NeedsSystem.apply_effects(c, def.get("effects", {}), fraction)
	EmotionSystem.apply_impulses(c, def.get("emotion_impulses", {}), fraction)
	c.activity_remaining -= step
	if c.activity_remaining > 0.0:
		return BTNode.RUNNING
	return BTNode.SUCCESS


func _bt_finish(_ctx: Dictionary, _dt: float) -> int:
	var id: String = c.current_activity
	var def: Dictionary = ActivityDB.get_def(id)
	var valence: float = float(def.get("memory_valence", 0.0)) + 0.3 * _start_urgency + rng.randfn(0.0, 0.1)
	valence = clampf(valence, -1.0, 1.0)
	if id != "idle":
		var m: Dictionary = MemorySystem.add(c, "activity", id, valence, 0.3 + 0.4 * absf(valence), _now)
		memory_added.emit(m)
	c.habits[id] = float(c.habits.get(id, 0.0)) + 1.0
	if id != "idle":
		Progress.bump(c, "activities")
		Progress.bump(c, "act_" + id)
	if id.begins_with("pet_"):
		PetSim.on_character_activity(c, id, _now, rng)
	var started: Dictionary = HealthSystem.on_activity(c, id, _now, rng)
	if not started.is_empty():
		health_event.emit({"event": "start", "id": started["id"]})
	if ActivityDB.get_def(id).has("requires_social"):
		var res: Dictionary = Social.on_character_activity(c, id, _now, rng)
		if not res.is_empty():
			res["activity"] = id
			social_event.emit(res)
	DesireSystem.fulfill(c, id)
	c.last_activity = id
	activities_finished += 1
	activity_finished.emit(id)
	if id == "sleep":
		_write_journal_if_due(_now, "day")
		if not DreamWriter.dreamt_today(c, _now):
			var dream: Dictionary = DreamWriter.generate(c, rng, _now, UtilityAI.weather == "storm")
			if not dream.is_empty():
				dream_added.emit(dream)
	return BTNode.SUCCESS


# ---------------------------------------------------------------- oyuncu önerisi

## Oyuncu bir aktivite önerir; karakter kabul eder, reddeder, erteler veya kararsız kalır.
func suggest(activity_id: String, now_unix: float) -> String:
	var hour: float = LifeClock.local_hour(now_unix)
	var evaluation: Dictionary = UtilityAI.evaluate_suggestion(c, activity_id, rng, hour, now_unix)
	var result: String = str(evaluation["result"])
	_apply_suggestion_result(activity_id, result, now_unix)
	suggestion_resolved.emit(activity_id, result)
	return result


func _apply_suggestion_result(activity_id: String, result: String, now_unix: float) -> void:
	var cfg: Dictionary = PConfig.simulation()["suggestion"]
	var bond: Dictionary = c.bond()
	var patience: float = float(c.personality.get("patience", 0.0))
	var valence: float = 0.0
	match result:
		"accepted":
			bond["trust"] = clampf(float(bond["trust"]) + 0.01, 0.0, 1.0)
			bond["familiarity"] = clampf(float(bond["familiarity"]) + 0.005, 0.0, 1.0)
			bond["annoyance"] = maxf(0.0, float(bond["annoyance"]) - 0.02)
			valence = 0.2
			start_activity(activity_id)
		"refused":
			bond["annoyance"] = clampf(
				float(bond["annoyance"]) + float(cfg["annoyance_per_refusal"]) * (1.0 - 0.5 * patience), 0.0, 1.0)
			if float(bond["annoyance"]) > 0.7:
				EmotionSystem.impulse(c, "anger", 0.1)
			valence = -0.1
		"postponed":
			DesireSystem.add_desire(
				c, activity_id, float(cfg["postpone_desire_strength"]),
				float(cfg["postpone_desire_ttl_sec"]), now_unix)
		"undecided":
			EmotionSystem.impulse(c, "anxiety", 0.03)
	var m: Dictionary = MemorySystem.add(c, "player_" + result, activity_id, valence, 0.35, now_unix)
	memory_added.emit(m)


## Oyuncu karaktere dokunur (gıdıklama, sevme). Karakter kendi durumuna göre tepki verir:
## "happy" | "annoyed" (çok sık dokunulursa) | "sleeping" (uyurken uyanmaz).
func touch(now_unix: float) -> String:
	var bond: Dictionary = c.bond()
	if RoomActivity.is_sleeping(c.current_activity):
		return "sleeping"
	_touch_times.append(now_unix)
	while not _touch_times.is_empty() and now_unix - float(_touch_times[0]) > 4.0:
		_touch_times.pop_front()
	var patience: float = float(c.personality.get("patience", 0.0))
	var limit: int = 5 + int(round(2.0 * patience))
	if _touch_times.size() > limit or float(bond["annoyance"]) > 0.75:
		bond["annoyance"] = clampf(float(bond["annoyance"]) + 0.06, 0.0, 1.0)
		EmotionSystem.impulse(c, "anger", 0.05)
		if now_unix - _last_touch_memory > 600.0:
			_last_touch_memory = now_unix
			memory_added.emit(MemorySystem.add(c, "player_annoyed", "", -0.2, 0.3, now_unix))
		return "annoyed"
	bond["affection"] = clampf(float(bond["affection"]) + 0.004, 0.0, 1.0)
	bond["familiarity"] = clampf(float(bond["familiarity"]) + 0.002, 0.0, 1.0)
	EmotionSystem.impulse(c, "happiness", 0.03)
	EmotionSystem.impulse(c, "loneliness", -0.04)
	NeedsSystem.apply_effects(c, {"social": 1.5})
	if now_unix - _last_touch_memory > 600.0:
		_last_touch_memory = now_unix
		memory_added.emit(MemorySystem.add(c, "player_touch", "", 0.4, 0.35, now_unix))
	return "happy"


func _decay_annoyance(dt_sec: float) -> void:
	var rate: float = float(PConfig.simulation()["suggestion"]["annoyance_decay_per_hour"])
	var bond: Dictionary = c.bond()
	bond["annoyance"] = maxf(0.0, float(bond["annoyance"]) - rate * dt_sec / 3600.0)


# ---------------------------------------------------------------- çevrimdışı zaman

## Uygulama kapalıyken geçen süreyi kontrollü adımlarla hesaplar. Ağır ceza yoktur:
## ihtiyaçlar ve sağlık tabanın altına inmez. Özet sözlüğü döndürür (boşsa süre çok kısa).
func catch_up(elapsed_sec: float, now_unix: float) -> Dictionary:
	var cfg: Dictionary = PConfig.simulation()["offline"]
	if elapsed_sec < float(cfg["min_elapsed_sec"]):
		return {}
	_now = now_unix
	var step: float = float(cfg["step_sec"])
	var simulated: float = minf(elapsed_sec, float(cfg["max_detailed_sec"]))
	var remaining: float = simulated
	var t: float = now_unix - simulated
	var counts: Dictionary = {}
	var life: String = ""
	c.current_activity = ""
	_tree = null
	while remaining > 0.0 and not LifeEnd.has_ended(c):
		var dt: float = minf(step, remaining)
		remaining -= dt
		t += dt
		c.age_years(t)
		NeedsSystem.tick(c, dt, true)
		HealthSystem.tick(c, dt, t, rng, true)
		var le: String = LifeEnd.tick(c, dt, t, rng, true)
		if le != "":
			life = le
			_on_life_event(le, t)
		Social.daily(c, t, rng)
		EmotionSystem.update(c, dt)
		DesireSystem.tick(c, rng, dt, t)
		var pick: Dictionary = UtilityAI.choose(c, rng, LifeClock.local_hour(t), t)
		var id: String = str(pick["activity"])
		var def: Dictionary = ActivityDB.get_def(id)
		var fraction: float = minf(1.0, dt / maxf(1.0, float(def["duration_sec"])))
		NeedsSystem.apply_effects(c, def.get("effects", {}), fraction)
		EmotionSystem.apply_impulses(c, def.get("emotion_impulses", {}), fraction)
		c.habits[id] = float(c.habits.get(id, 0.0)) + fraction
		c.last_activity = id
		counts[id] = int(counts.get(id, 0)) + 1
	var player_rel: Dictionary = c.player_relationship()
	Relationship.set_dim(player_rel, "annoyance", 0.0)
	if elapsed_sec > 86400.0:
		EmotionSystem.impulse(c, "loneliness", 0.2)
		EmotionSystem.impulse(c, "happiness", 0.15)
		# Özlem, karakterin oyuncuya bağlılığıyla orantılı artar.
		Relationship.add(player_rel, "longing", 0.2 * (0.5 + Relationship.get_dim(player_rel, "attachment")))
	var top: Array = counts.keys()
	top.sort_custom(func(a: String, b: String) -> bool: return int(counts[a]) > int(counts[b]))
	if top.size() > 3:
		top = top.slice(0, 3)
	var pet_top: Dictionary = PetSim.catch_up(c, elapsed_sec, now_unix, rng)
	var passed: Array = []
	for gone in LifeEnd.tick_pets(c, minf(elapsed_sec, 3.0 * 86400.0), now_unix, rng):
		_on_pet_passed(gone, now_unix)
		passed.append(str(gone["name"]))
	var dream: Dictionary = {}
	if counts.has("sleep") and not DreamWriter.dreamt_today(c, now_unix) and not LifeEnd.has_ended(c):
		dream = DreamWriter.generate(c, rng, now_unix)
	var away_memory: Dictionary = MemorySystem.add(c, "away", "", 0.0, 0.4, now_unix)
	memory_added.emit(away_memory)
	var entry: Dictionary = JournalWriter.generate(c, rng, now_unix - simulated, now_unix, "away", elapsed_sec)
	_push_journal(entry, now_unix)
	return {
		"elapsed_sec": elapsed_sec,
		"simulated_sec": simulated,
		"hours": elapsed_sec / 3600.0,
		"top_activities": top,
		"dominant_emotion": EmotionSystem.dominant(c),
		"pets": pet_top,
		"pets_passed": passed,
		"dream": dream,
		"life_event": life,
	}


# ---------------------------------------------------------------- günlük

func _write_journal_if_due(now_unix: float, kind: String, periodic: bool = false) -> void:
	var jcfg: Dictionary = PConfig.simulation()["journal"]
	var gap: float = float(jcfg["min_gap_sec"]) * (1.5 if periodic else 1.0)
	if now_unix - c.last_journal_unix < gap:
		return
	var fresh: Array = MemorySystem.in_window(c, c.last_journal_unix, now_unix, "")
	if fresh.size() < int(jcfg["min_new_memories"]):
		return
	var entry: Dictionary = JournalWriter.generate(c, rng, c.last_journal_unix, now_unix, kind)
	_push_journal(entry, now_unix)


## İlk günlük sayfası: doğum, evlat edinilme ya da yeni başlangıç.
func write_first_entry(now_unix: float) -> void:
	var kind: String = "birth"
	if c.mode == "dream_child" and str(c.mode_options.get("origin", "")) == "adopted":
		kind = "adopted"
	elif c.age_years(now_unix) >= 3.0:
		kind = "start"
	var lines: Array = PConfig.journal().get("firsts", {}).get(kind, [])
	if lines.is_empty():
		return
	var entry: Dictionary = {
		"id": "j%d" % (c.journal.size() + 1), "t": now_unix,
		"date": LifeClock.local_date_key(now_unix), "kind": "first",
		"text": str(lines[rng.randi() % lines.size()]["text"]), "tpl": [],
	}
	_push_journal(entry, now_unix)


## Yaşam dönümü (yeni evre): anı + günlük satırı. Ödülü GameState verir.
func mark_stage_change(new_stage: String, now_unix: float) -> void:
	c.stats["stage_" + new_stage] = 1
	var m: Dictionary = MemorySystem.add(c, "life_event", "stage_" + new_stage, 0.7, 0.95, now_unix)
	memory_added.emit(m)
	var text: String = str(PConfig.journal().get("stages", {}).get(new_stage, ""))
	if text != "":
		_push_journal({
			"id": "j%d" % (c.journal.size() + 1), "t": now_unix,
			"date": LifeClock.local_date_key(now_unix), "kind": "stage", "text": text, "tpl": [],
		}, now_unix)


func _check_day_roll(now_unix: float) -> void:
	var key: String = LifeClock.local_date_key(now_unix)
	if c.last_day_key == key:
		return
	c.last_day_key = key
	for ev in Social.daily(c, now_unix, rng):
		social_event.emit(ev)
	Reflection.drift(c)
	# Öz değerlendirme 5 yaşından itibaren (bebek kendine dair sayfa yazmaz).
	if c.age_cache >= 5.0:
		var page: Dictionary = Reflection.maybe_reflect(c, now_unix, rng)
		if not page.is_empty():
			_push_journal(page, now_unix)
	_write_journal_if_due(now_unix, "day")


## Yaşamın sonu: son dönemde günlüğe veda düşünceleri yazılır.
func _on_life_event(kind: String, now_unix: float) -> void:
	if kind == "final_started":
		var text: String = str(PConfig.journal().get("final_days", ""))
		if text != "":
			_push_journal({"id": "j%d" % (c.journal.size() + 1), "t": now_unix,
				"date": LifeClock.local_date_key(now_unix), "kind": "final", "text": text, "tpl": []}, now_unix)
	life_event.emit(kind)


func _on_pet_passed(p: Dictionary, now_unix: float) -> void:
	var lines: Array = PConfig.journal().get("pet_lost", [])
	if not lines.is_empty():
		var text: String = str(lines[rng.randi() % lines.size()]).replace("{pet}", str(p.get("name", "")))
		_push_journal({"id": "j%d" % (c.journal.size() + 1), "t": now_unix,
			"date": LifeClock.local_date_key(now_unix), "kind": "pet_lost", "text": text, "tpl": []}, now_unix)
	pet_passed.emit(p)


func _push_journal(entry: Dictionary, now_unix: float) -> void:
	c.journal.append(entry)
	Progress.bump(c, "journal_pages")
	c.last_journal_unix = now_unix
	var keep: int = int(PConfig.simulation()["journal"]["keep"])
	while c.journal.size() > keep:
		c.journal.remove_at(0)
	journal_added.emit(entry)
