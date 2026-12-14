class_name PetSim
extends RefCounted
## Evcil hayvan simülasyonu. İnsan simülasyonundan sade ama aynı ilke: hayvan da kendi kararını
## verir (uyur, yer, oynar, peşinden gelir, üzgün karakterin yanına yatar).
## Hayvanlar karakter kaydında (c.pets) sözlük olarak tutulur; bu sınıf autoload'a ve sahneye
## bağımlı değildir, testlerden doğrudan çağrılır.
##
## Ağır ceza yok: ihtiyaçlar tabanın (need_floor) altına inmez, hayvan bakımsızlıktan ölmez.
## Hayvanın kaybı ve Yaşam Arşivi Paket 3'te (sağlık ve ölüm) gelecek.

const PATH := "res://data/configurations/pets.json"
const NEED_IDS: Array[String] = ["hunger", "energy", "hygiene", "fun", "affection"]


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func species_ids() -> Array:
	return cfg().get("species", {}).keys()


static func species_def(sp: String) -> Dictionary:
	return cfg().get("species", {}).get(sp, {})


static func species_label(sp: String) -> String:
	return str(species_def(sp).get("label", sp))


static func max_pets() -> int:
	return int(cfg().get("max_pets", 2))


static func need_floor() -> float:
	return float(cfg().get("need_floor", 15.0))


static func activity_label(id: String) -> String:
	return str(cfg().get("activities", {}).get(id, {}).get("label", id))


static func habitat(p: Dictionary) -> String:
	return str(species_def(str(p.get("species", ""))).get("habitat", "floor"))


static func actions(p: Dictionary) -> Array:
	return species_def(str(p.get("species", ""))).get("actions", [])


static func can_adopt(c: CharacterData) -> bool:
	return c.pets.size() < max_pets()


static func find(c: CharacterData, pet_id: String) -> Dictionary:
	for p in c.pets:
		if str(p.get("id", "")) == pet_id:
			return p
	return {}


static func rel_id(p: Dictionary) -> String:
	return "pet:" + str(p.get("id", ""))


# ---------------------------------------------------------------- oluşturma ve sahiplenme

static func create(species: String, pet_name: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var def: Dictionary = species_def(species)
	var personality: Dictionary = {}
	var base: Dictionary = def.get("traits", {})
	for t in base.keys():
		personality[t] = clampf(float(base[t]) + rng.randfn(0.0, 0.15), 0.0, 1.0)
	var needs: Dictionary = {}
	for n in NEED_IDS:
		needs[n] = 80.0
	var shy: float = float(personality.get("shyness", 0.5))
	return {
		"id": "pet_%d_%04x" % [int(now_unix), rng.randi() & 0xffff],
		"species": species,
		"name": pet_name.strip_edges() if pet_name.strip_edges() != "" else suggest_name(rng, []),
		"born": now_unix,
		"adopted": now_unix,
		"life_days": float(def.get("life_days", 20.0)),
		"needs": needs,
		"personality": personality,
		"bond_char": {"trust": 0.35 - 0.2 * shy, "closeness": 0.1},
		"bond_player": {"trust": 0.3 - 0.2 * shy, "closeness": 0.05},
		"activity": "idle",
		"left": 60.0,
		"room": "living",
		"bowl": 1,
		"memories": [],
		"stats": {"plays": 0, "feeds": 0, "touches": 0},
	}


static func suggest_name(rng: RandomNumberGenerator, taken: Array) -> String:
	var names: Array = cfg().get("names", ["Pamuk"])
	for i in 8:
		var n: String = str(names[rng.randi() % names.size()])
		if not taken.has(n):
			return n
	return str(names[0])


static func taken_names(c: CharacterData) -> Array:
	var out: Array = []
	for p in c.pets:
		out.append(str(p.get("name", "")))
	return out


## Sahiplenir. Sınır doluysa ya da tür bilinmiyorsa boş sözlük döner.
static func adopt(c: CharacterData, species: String, pet_name: String, now_unix: float,
		rng: RandomNumberGenerator, from_stray: bool = false) -> Dictionary:
	if not can_adopt(c) or species_def(species).is_empty():
		return {}
	var p: Dictionary = create(species, pet_name, now_unix, rng)
	if from_stray:
		p["bond_player"]["trust"] = 0.55
		p["bond_char"]["trust"] = 0.4
	c.pets.append(p)
	var rel: Dictionary = c.relationship_with(rel_id(p), Relationship.KIND_PET, now_unix)
	Relationship.add(rel, "familiarity", 0.1)
	Relationship.add(rel, "affection", 0.15)
	add_memory(p, "stray_home" if from_stray else "adopted", now_unix)
	MemorySystem.add(c, "life_event", "pet_adopted", 0.7, 0.8, now_unix)
	Progress.bump(c, "pets")
	Progress.collect(c, "species", species)
	if from_stray:
		Progress.bump(c, "stray_adopted")
	return p


static func add_memory(p: Dictionary, kind: String, now_unix: float) -> void:
	var list: Array = p.get("memories", [])
	list.append({"t": now_unix, "kind": kind})
	while list.size() > 15:
		list.remove_at(0)
	p["memories"] = list


static func has_memory(p: Dictionary, kind: String) -> bool:
	for m in p.get("memories", []):
		if str(m.get("kind", "")) == kind:
			return true
	return false


# ---------------------------------------------------------------- yaş ve durum

static func age_fraction(p: Dictionary, now_unix: float) -> float:
	return maxf(0.0, now_unix - float(p.get("born", now_unix))) / (maxf(1.0, float(p.get("life_days", 20.0))) * 86400.0)


static func stage(p: Dictionary, now_unix: float) -> Dictionary:
	var f: float = age_fraction(p, now_unix)
	var stages: Array = cfg().get("stages", [])
	for s in stages:
		if f < float(s["until"]):
			return s
	return stages.back() if not stages.is_empty() else {"id": "adult", "label": "", "scale": 1.0}


static func is_sleeping(p: Dictionary) -> bool:
	return str(p.get("activity", "")) == "sleep"


## Görünüş ve konuşma için kısa ruh hâli.
static func mood(p: Dictionary) -> String:
	if is_sleeping(p):
		return "sleep"
	var n: Dictionary = p.get("needs", {})
	if float(n.get("hunger", 100.0)) < 30.0:
		return "hungry"
	if float(n.get("hygiene", 100.0)) < 25.0:
		return "dirty"
	if float(n.get("affection", 100.0)) < 28.0 or float(n.get("fun", 100.0)) < 25.0:
		return "sad"
	var avg: float = 0.0
	for k in NEED_IDS:
		avg += float(n.get(k, 0.0))
	if avg / NEED_IDS.size() >= 62.0:
		return "happy"
	return "calm"


static func _clamp_need(p: Dictionary, n: String, value: float) -> void:
	p["needs"][n] = clampf(value, need_floor(), 100.0)


static func add_need(p: Dictionary, n: String, amount: float) -> void:
	var cur: float = float(p["needs"].get(n, 80.0))
	# Taban yalnızca düşüşü durdurur; zaten tabanın altındaysa yükselmeye engel olmaz.
	p["needs"][n] = clampf(cur + amount, minf(cur, need_floor()), 100.0)


static func _bond(p: Dictionary, who: String, dim: String, amount: float) -> void:
	var b: Dictionary = p.get(who, {})
	b[dim] = clampf(float(b.get(dim, 0.0)) + amount, 0.0, 1.0)
	p[who] = b


static func _trait(p: Dictionary, t: String) -> float:
	return float(p.get("personality", {}).get(t, 0.5))


# ---------------------------------------------------------------- zaman

## Bütün hayvanları dt saniye ilerletir. Sinyal yerine olay listesi döner (UI isterse kullanır).
static func tick(c: CharacterData, dt: float, now_unix: float, rng: RandomNumberGenerator, offline: bool = false) -> void:
	for p in c.pets:
		_tick_pet(c, p, dt, now_unix, rng, offline)


static func _tick_pet(c: CharacterData, p: Dictionary, dt: float, now_unix: float,
		rng: RandomNumberGenerator, offline: bool) -> void:
	var def: Dictionary = species_def(str(p.get("species", "")))
	var hours: float = dt / 3600.0
	var decay: Dictionary = def.get("decay", {})
	for n in NEED_IDS:
		var cur: float = float(p["needs"].get(n, 80.0))
		var lowest: float = minf(cur, need_floor())
		p["needs"][n] = clampf(maxf(lowest, cur - float(decay.get(n, 2.0)) * hours), 0.0, 100.0)
	var act: String = str(p.get("activity", "idle"))
	var adef: Dictionary = cfg().get("activities", {}).get(act, {})
	var dur: float = maxf(1.0, float(adef.get("dur", 180.0)))
	var step: float = minf(dt, maxf(0.0, float(p.get("left", 0.0))))
	var effects: Dictionary = adef.get("effects", {})
	for n in effects.keys():
		add_need(p, str(n), float(effects[n]) * step / dur)
	p["left"] = float(p.get("left", 0.0)) - dt
	if act == "comfort" and not offline and _same_room_as_character(c, p):
		# Hayvanın yakınlığı karakterin üzüntüsünü ve yalnızlığını hafifletir.
		var k: float = 0.004 * dt * (0.5 + float(p["bond_char"].get("closeness", 0.0)))
		EmotionSystem.impulse(c, "sadness", -k)
		EmotionSystem.impulse(c, "loneliness", -k)
	if float(p["left"]) <= 0.0:
		_choose(c, p, now_unix, rng)


static func character_room(c: CharacterData) -> String:
	var r: String = RoomActivity.room_for(c.current_activity)
	# Karakter evin dışındaysa (doktor, okul) hayvan evde, oturma odasında bekler.
	return r if r != "" and RoomActivity.room_ids().has(r) else "living"


static func _same_room_as_character(c: CharacterData, p: Dictionary) -> bool:
	return str(p.get("room", "")) == character_room(c)


## Hayvanın kendi kararı: ihtiyaç, kişilik, günün saati ve karakterin ruh hâli.
static func _choose(c: CharacterData, p: Dictionary, now_unix: float, rng: RandomNumberGenerator) -> void:
	var def: Dictionary = species_def(str(p.get("species", "")))
	var allowed: Array = def.get("activities", ["idle"])
	var n: Dictionary = p["needs"]
	var hour: float = LifeClock.local_hour(now_unix)
	var sleepy_time: bool = _in_hours(hour, def.get("sleep_hours", [22, 7])) or hour >= 23.0 or hour < 6.0
	var sad_char: bool = float(c.emotions.get("sadness", 0.0)) > 0.4 or float(c.emotions.get("loneliness", 0.0)) > 0.5
	var best: String = "idle"
	var best_score: float = -INF
	for a in allowed:
		var id: String = str(a)
		var s: float = 0.0
		match id:
			"idle":
				s = 0.25
			"sleep":
				s = _urg(n, "energy") * 1.5 + (0.55 if sleepy_time else -0.2) + (0.8 if p.has("final_since") else 0.0)
			"eat":
				s = _urg(n, "hunger") * 1.7 if int(p.get("bowl", 0)) > 0 else -INF
			"play":
				s = _urg(n, "fun") * 1.1 + 0.35 * _trait(p, "playfulness") - (0.6 if float(n["energy"]) < 25.0 else 0.0)
			"groom":
				s = _urg(n, "hygiene") * 1.2
			"wander":
				s = 0.15 + 0.4 * _trait(p, "curiosity")
			"follow":
				s = _urg(n, "affection") * 0.9 + 0.35 * _trait(p, "loyalty") - 0.3 * _trait(p, "independence")
			"comfort":
				s = (0.5 + 1.2 * float(p["bond_char"].get("closeness", 0.0)) + 0.3 * _trait(p, "loyalty")) if sad_char else -INF
			"swim":
				s = 0.3 + _urg(n, "fun")
			"sing":
				s = 0.2 + _urg(n, "fun") * 0.8 + (0.3 if hour >= 6.0 and hour < 10.0 else 0.0)
		s += rng.randf() * 0.3
		if s > best_score:
			best_score = s
			best = id
	start(c, p, best, rng)


static func _urg(n: Dictionary, key: String) -> float:
	return NeedsSystem.urgency(float(n.get(key, 100.0)))


static func _in_hours(hour: float, span: Array) -> bool:
	if span.size() < 2:
		return false
	var s: float = float(span[0])
	var e: float = float(span[1])
	return (hour >= s and hour < e) if s <= e else (hour >= s or hour < e)


static func start(c: CharacterData, p: Dictionary, act: String, rng: RandomNumberGenerator) -> void:
	var adef: Dictionary = cfg().get("activities", {}).get(act, {})
	p["activity"] = act
	p["left"] = float(adef.get("dur", 180.0)) * rng.randf_range(0.8, 1.2)
	if act == "eat":
		p["bowl"] = maxi(0, int(p.get("bowl", 0)) - 1)
	if habitat(p) != "floor":
		p["room"] = "living"
		return
	match act:
		"follow", "comfort":
			p["room"] = character_room(c)
		"eat":
			p["room"] = "kitchen"
		"wander":
			var rooms: Array = RoomActivity.room_ids()
			p["room"] = str(rooms[rng.randi() % rooms.size()]) if not rooms.is_empty() else "living"
		"sleep":
			if rng.randf() < 0.5 * _trait(p, "loyalty"):
				p["room"] = character_room(c)


## Uygulama kapalıyken: kontrollü adımlar. Karakter (5 yaş ve üstü) kabı boş kalan hayvanı besler.
static func catch_up(c: CharacterData, elapsed_sec: float, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	if c.pets.is_empty() or elapsed_sec <= 0.0:
		return {}
	var step: float = float(cfg().get("offline_step_sec", 300.0))
	var simulated: float = minf(elapsed_sec, 3.0 * 86400.0)
	var t: float = now_unix - simulated
	var counts: Dictionary = {}
	var caretaker: bool = c.age_cache >= 5.0
	while simulated > 0.0:
		var dt: float = minf(step, simulated)
		simulated -= dt
		t += dt
		for p in c.pets:
			if caretaker and float(p["needs"]["hunger"]) < 45.0 and int(p.get("bowl", 0)) <= 0:
				p["bowl"] = 2
			_tick_pet(c, p, dt, t, rng, true)
			var key: String = str(p["id"])
			if not counts.has(key):
				counts[key] = {}
			var a: String = str(p.get("activity", "idle"))
			counts[key][a] = int(counts[key].get(a, 0)) + 1
	var out: Dictionary = {}
	for p in c.pets:
		var cnt: Dictionary = counts.get(str(p["id"]), {})
		var top: String = "idle"
		for a in cnt.keys():
			if int(cnt[a]) > int(cnt.get(top, 0)):
				top = str(a)
		out[str(p["id"])] = top
	return out


# ---------------------------------------------------------------- oyuncunun etkileşimi

## Sevme. "happy" | "annoyed" (çok sık) | "shy" (henüz güvenmiyor) | "sleeping"
static func touch(c: CharacterData, p: Dictionary, now_unix: float, rng: RandomNumberGenerator) -> String:
	if is_sleeping(p):
		return "sleeping"
	var times: Array = p.get("_touch", [])
	times.append(now_unix)
	var window: float = float(cfg().get("touch_window_sec", 5.0))
	while not times.is_empty() and now_unix - float(times[0]) > window:
		times.pop_front()
	p["_touch"] = times
	var limit: int = 6 - int(round(3.0 * _trait(p, "independence")))
	if times.size() > limit:
		add_need(p, "affection", -2.0)
		return "annoyed"
	if float(p["bond_player"].get("trust", 0.0)) < 0.25 and rng.randf() < _trait(p, "shyness"):
		_bond(p, "bond_player", "trust", 0.02)
		return "shy"
	add_need(p, "affection", 12.0)
	_bond(p, "bond_player", "closeness", 0.01)
	_bond(p, "bond_player", "trust", 0.006)
	p["stats"]["touches"] = int(p["stats"].get("touches", 0)) + 1
	if not has_memory(p, "first_touch"):
		add_memory(p, "first_touch", now_unix)
	Progress.bump(c, "pet_touches")
	return "happy"


static func food_fits(p: Dictionary, item_id: String) -> bool:
	return species_def(str(p.get("species", ""))).get("foods", []).has(item_id)


## Oyuncu mama verir (envanterden). "accepted" | "full" | "wrong_food" | "sleeping" | "empty"
static func feed(c: CharacterData, p: Dictionary, item_id: String, now_unix: float, rng: RandomNumberGenerator) -> String:
	if not food_fits(p, item_id):
		return "wrong_food"
	if Inventory.count(c, item_id) <= 0:
		return "empty"
	if is_sleeping(p):
		return "sleeping"
	if float(p["needs"]["hunger"]) > 85.0:
		return "full"
	Inventory.take(c, item_id)
	add_need(p, "hunger", float(ItemDB.get_def(item_id).get("value", 50.0)))
	_bond(p, "bond_player", "trust", 0.02)
	_bond(p, "bond_player", "closeness", 0.008)
	p["stats"]["feeds"] = int(p["stats"].get("feeds", 0)) + 1
	p["bowl"] = int(p.get("bowl", 0)) + 1   # oyuncunun mamasını kaba koyar; start() onu yer
	start(c, p, "eat", rng)
	if not has_memory(p, "first_feed"):
		add_memory(p, "first_feed", now_unix)
	Progress.bump(c, "pet_feeds")
	return "accepted"


## Oyun: hayvan isteksizse ya da yorgunsa reddedebilir. "accepted" | "tired" | "refused" | "sleeping" | "cant"
static func play(c: CharacterData, p: Dictionary, now_unix: float, rng: RandomNumberGenerator) -> String:
	if not actions(p).has("play"):
		return "cant"
	if is_sleeping(p):
		return "sleeping"
	if float(p["needs"]["energy"]) < 20.0:
		return "tired"
	var refuse: float = (1.0 - _trait(p, "playfulness")) * 0.3 + _trait(p, "independence") * 0.15
	if float(p["needs"]["fun"]) < 40.0:
		refuse *= 0.4
	if rng.randf() < refuse:
		return "refused"
	var act: String = "sing" if species_def(str(p["species"])).get("activities", []).has("sing") \
		and not species_def(str(p["species"])).get("activities", []).has("play") else "play"
	start(c, p, act, rng)
	add_need(p, "fun", 12.0)
	_bond(p, "bond_player", "closeness", 0.015)
	p["stats"]["plays"] = int(p["stats"].get("plays", 0)) + 1
	if not has_memory(p, "first_play"):
		add_memory(p, "first_play", now_unix)
	Progress.bump(c, "pet_plays")
	return "accepted"


## Temizlik: "wash" (köpek; banyoyu sevmeyebilir), "brush" (kedi/tavşan), "clean" (kafes/fanus).
## "accepted" | "refused" | "sleeping" | "cant"
static func clean(c: CharacterData, p: Dictionary, kind: String, rng: RandomNumberGenerator) -> String:
	if not actions(p).has(kind):
		return "cant"
	if kind != "clean" and is_sleeping(p):
		return "sleeping"
	match kind:
		"wash":
			if float(p["needs"]["hygiene"]) > 40.0 and rng.randf() < 0.3:
				return "refused"
			_clamp_need(p, "hygiene", 100.0)
			add_need(p, "fun", -5.0)
		"brush":
			add_need(p, "hygiene", 35.0)
			add_need(p, "affection", 8.0)
			_bond(p, "bond_player", "closeness", 0.008)
		"clean":
			_clamp_need(p, "hygiene", 100.0)
	Progress.bump(c, "pet_cleans")
	return "accepted"


# ---------------------------------------------------------------- karakterin etkinlikleri

## Etkinliğin şartını sağlayan bir hayvan var mı? (activities.json → requires_pet)
static func matches(c: CharacterData, req: Dictionary) -> bool:
	return not target_for(c, req).is_empty()


static func target_for(c: CharacterData, req: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_need: float = INF
	for p in c.pets:
		if req.has("action") and not actions(p).has(str(req["action"])):
			continue
		if req.has("habitat") and habitat(p) != str(req["habitat"]):
			continue
		if req.has("habitat_in") and not (req["habitat_in"] as Array).has(habitat(p)):
			continue
		var ok: bool = true
		var lowest: float = 100.0
		var below: Dictionary = req.get("need_below", {})
		for n in below.keys():
			var v: float = float(p["needs"].get(n, 100.0))
			if v >= float(below[n]):
				ok = false
			lowest = minf(lowest, v)
		if not ok:
			continue
		if below.is_empty():
			lowest = float(p["needs"].get("affection", 100.0))
		if lowest < best_need:
			best_need = lowest
			best = p
	return best


## Karakter bir hayvan etkinliğini bitirdiğinde hayvana ve ilişkiye etkisi.
static func on_character_activity(c: CharacterData, act_id: String, now_unix: float, rng: RandomNumberGenerator) -> void:
	var req: Dictionary = ActivityDB.get_def(act_id).get("requires_pet", {})
	var p: Dictionary = target_for(c, req)
	if p.is_empty():
		return
	var rel: Dictionary = c.relationship_with(rel_id(p), Relationship.KIND_PET, now_unix)
	match act_id:
		"pet_play":
			add_need(p, "fun", 30.0)
			add_need(p, "energy", -8.0)
			_bond(p, "bond_char", "closeness", 0.03)
			add_memory(p, "played_with_char", now_unix)
			Relationship.add(rel, "affection", 0.02)
		"pet_cuddle":
			add_need(p, "affection", 30.0)
			_bond(p, "bond_char", "closeness", 0.04)
			_bond(p, "bond_char", "trust", 0.02)
			Relationship.add(rel, "affection", 0.03)
			Relationship.add(rel, "attachment", 0.01)
			Progress.bump(c, "pet_cuddles")
		"pet_feed":
			for q in c.pets:
				if float(q["needs"]["hunger"]) < 60.0:
					q["bowl"] = maxi(int(q.get("bowl", 0)), 2)
			_bond(p, "bond_char", "trust", 0.02)
		"pet_watch":
			add_need(p, "affection", 10.0)
			_bond(p, "bond_char", "closeness", 0.01)
	Relationship.add(rel, "familiarity", 0.02)


# ---------------------------------------------------------------- sokak hayvanı

## Günde bir kez: bahçeye sahipsiz bir hayvan gelebilir. Beslendikçe güveni artar.
static func daily_stray(c: CharacterData, now_unix: float, rng: RandomNumberGenerator) -> bool:
	var key: String = LifeClock.local_date_key(now_unix)
	if str(c.stray.get("checked", "")) == key:
		return false
	c.stray["checked"] = key
	var scfg: Dictionary = cfg().get("stray", {})
	if c.stray.has("species"):
		var gone_after: float = float(scfg.get("leave_after_days", 4)) * 86400.0
		if now_unix - float(c.stray.get("last_fed", now_unix)) > gone_after:
			c.stray = {"checked": key}
		return false
	if not can_adopt(c):
		return false
	if rng.randf() >= float(scfg.get("chance_per_day", 0.4)):
		return false
	var options: Array = scfg.get("species", ["cat"])
	c.stray = {
		"checked": key, "species": str(options[rng.randi() % options.size()]),
		"trust": 0.0, "appeared": now_unix, "last_fed": now_unix, "fed_day": "",
	}
	return true


static func has_stray(c: CharacterData) -> bool:
	return c.stray.has("species")


## "fed" | "ready" (artık sahiplenilebilir) | "already" (bugün beslendi) | "wrong_food" | "empty" | "none"
static func feed_stray(c: CharacterData, item_id: String, now_unix: float) -> String:
	if not has_stray(c):
		return "none"
	if not species_def(str(c.stray["species"])).get("foods", []).has(item_id):
		return "wrong_food"
	var key: String = LifeClock.local_date_key(now_unix)
	if str(c.stray.get("fed_day", "")) == key:
		return "already"
	if not Inventory.take(c, item_id):
		return "empty"
	c.stray["trust"] = minf(1.0, float(c.stray.get("trust", 0.0)) + float(cfg().get("stray", {}).get("trust_per_feed", 0.34)))
	c.stray["fed_day"] = key
	c.stray["last_fed"] = now_unix
	return "ready" if float(c.stray["trust"]) >= 0.99 else "fed"


static func adopt_stray(c: CharacterData, pet_name: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	if not has_stray(c) or float(c.stray.get("trust", 0.0)) < 0.99:
		return {}
	var p: Dictionary = adopt(c, str(c.stray["species"]), pet_name, now_unix, rng, true)
	if not p.is_empty():
		c.stray = {"checked": str(c.stray.get("checked", ""))}
	return p
