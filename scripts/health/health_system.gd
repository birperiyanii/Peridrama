class_name HealthSystem
extends RefCounted
## Sağlık ve hastalıklar (data/configurations/illnesses.json).
## Kategoriler: enfeksiyon, geçici rahatsızlık, diş, yaralanma, kronik (doğuştan), yaşlılık,
## ruhsal/duygusal dönem. Her durumun başlangıcı, belirtisi, şiddeti, süresi, tedavisi ve
## iyileşmesi vardır. Hastalık her karakterde görülmez, hiçbiri öldürücü değildir ve
## karakterin kimliğinin tamamı hâline gelmez: belirtiler ihtiyaçları ve duyguları biraz etkiler,
## bazı etkinlikleri geçici olarak engeller.
##
## Durum c.health_state içinde: conditions (etkin), history, traits (doğuştan), sayaçlar.
## Uygulama kapalıyken yeni hastalık başlamaz; var olanlar iyileşmeye devam eder.

const PATH := "res://data/configurations/illnesses.json"


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func def(id: String) -> Dictionary:
	return cfg().get("conditions", {}).get(id, {})


static func label(id: String) -> String:
	return str(def(id).get("label", id))


static func state(c: CharacterData) -> Dictionary:
	if not c.health_state.has("conditions"):
		c.health_state["conditions"] = []
	return c.health_state


static func active(c: CharacterData) -> Array:
	return state(c)["conditions"]


static func is_sick(c: CharacterData) -> bool:
	return not active(c).is_empty()


static func has(c: CharacterData, id: String) -> bool:
	for cond in active(c):
		if str(cond["id"]) == id:
			return true
	return false


## Görünüş için: en şiddetli durumun görünümü ("cold", "fever", "tooth"...). Yoksa "".
static func look(c: CharacterData) -> String:
	var best: Dictionary = {}
	for cond in active(c):
		if best.is_empty() or int(cond["severity"]) > int(best["severity"]):
			best = cond
	return "" if best.is_empty() else str(def(str(best["id"])).get("look", ""))


## Etkinlik hastalık yüzünden engelli mi? (ör. grip varken bahçede top oynanmaz)
static func blocks(c: CharacterData, activity: String) -> bool:
	for cond in active(c):
		if (def(str(cond["id"])).get("blocked", []) as Array).has(activity):
			return true
	return false


static func has_trait(c: CharacterData, t: String) -> bool:
	return (state(c).get("traits", []) as Array).has(t)


## Doğuştan gelen yatkınlıklar (yeni karakter ya da eski kayıt için, kimlikten belirlenir).
static func assign_traits(c: CharacterData) -> void:
	var st: Dictionary = state(c)
	if st.has("traits"):
		return
	var traits: Array = []
	var gen: Dictionary = cfg().get("genetic", {})
	for t in gen.keys():
		var roll: float = float(absi(hash(c.id + ":" + str(t))) % 10000) / 10000.0
		if roll < float(gen[t].get("chance", 0.0)):
			traits.append(str(t))
	st["traits"] = traits


# ---------------------------------------------------------------- zaman

static func tick(c: CharacterData, dt: float, now_unix: float, rng: RandomNumberGenerator, offline: bool = false) -> Array:
	var events: Array = []
	var st: Dictionary = state(c)
	var hours: float = dt / 3600.0
	var needs_cfg: Dictionary = PConfig.simulation()["needs"]
	var still: Array = []
	for cond in active(c):
		var d: Dictionary = def(str(cond["id"]))
		var sev: float = float(cond.get("severity", 1))
		var decay: Dictionary = d.get("decay", {})
		for n in decay.keys():
			if c.needs.has(n):
				var extra: float = (float(decay[n]) - 1.0) * float(needs_cfg.get(n, {}).get("decay_per_hour", 0.0)) * hours * (0.7 + 0.3 * sev)
				c.needs[n] = clampf(float(c.needs[n]) - extra, _floor(offline), 100.0)
		var drain: float = float(d.get("health_drain", 0.0)) * hours * (0.6 + 0.4 * sev)
		c.needs["health"] = clampf(float(c.needs.get("health", 100.0)) - drain, _health_floor(offline), 100.0)
		if not offline:
			var emo: Dictionary = d.get("emotions", {})
			for e in emo.keys():
				EmotionSystem.impulse(c, str(e), float(emo[e]) * hours)
		cond["left"] = float(cond.get("left", 0.0)) - dt
		if float(cond["left"]) <= 0.0:
			events.append(_recover(c, cond, now_unix))
		else:
			still.append(cond)
	st["conditions"] = still
	# uzun süren üzüntü takibi (hüzünlü dönem)
	var sad: float = float(c.emotions.get("sadness", 0.0))
	var sh: float = float(st.get("sad_hours", 0.0))
	st["sad_hours"] = sh + hours if sad > 0.55 else maxf(0.0, sh - hours * 0.5)
	if offline:
		return events
	st["check_acc"] = float(st.get("check_acc", 0.0)) + dt
	var every: float = float(cfg().get("check_every_sec", 1800.0))
	if float(st["check_acc"]) >= every:
		var span: float = float(st["check_acc"])
		st["check_acc"] = 0.0
		var started: Dictionary = roll(c, span, now_unix, rng)
		if not started.is_empty():
			events.append({"event": "start", "id": started["id"]})
	return events


static func _floor(offline: bool) -> float:
	return float(PConfig.simulation()["offline"]["need_floor"]) if offline else 0.0


static func _health_floor(offline: bool) -> float:
	return float(PConfig.simulation()["offline"]["health_floor"]) if offline else 15.0


## Belirli bir sürede (span sn) başlama olasılıklarını dener. En fazla bir durum başlatır.
static func roll(c: CharacterData, span: float, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	if active(c).size() >= int(cfg().get("max_active", 2)):
		return {}
	var st: Dictionary = state(c)
	if float(st.get("sad_hours", 0.0)) >= float(def("blue_period").get("sad_hours", 10.0)) \
			and not has(c, "blue_period") and c.age_cache >= float(def("blue_period").get("min_age", 6.0)):
		st["sad_hours"] = 0.0
		return start(c, "blue_period", now_unix, rng)
	var conds: Dictionary = cfg().get("conditions", {})
	for id in conds.keys():
		var d: Dictionary = conds[id]
		var chance: float = float(d.get("chance_per_day", 0.0))
		if chance <= 0.0 or has(c, str(id)):
			continue
		if c.age_cache < float(d.get("min_age", 0.0)):
			continue
		if d.has("requires_trait") and not has_trait(c, str(d["requires_trait"])):
			continue
		var p: float = chance * (span / 86400.0) * risk(c, d, now_unix)
		if rng.randf() < p:
			return start(c, str(id), now_unix, rng)
	return {}


## Risk çarpanı: bakım (temizlik, sağlık), mevsim, hava, yaş, tatlı ve diş fırçalama.
static func risk(c: CharacterData, d: Dictionary, now_unix: float) -> float:
	var r: Dictionary = d.get("risk", {})
	var m: float = 1.0
	if r.has("hygiene_below") and float(c.needs.get("hygiene", 100.0)) < float(r["hygiene_below"][0]):
		m *= float(r["hygiene_below"][1])
	if r.has("health_below") and float(c.needs.get("health", 100.0)) < float(r["health_below"][0]):
		m *= float(r["health_below"][1])
	if r.has("age_below") and c.age_cache < float(r["age_below"][0]):
		m *= float(r["age_below"][1])
	if r.has("age_above") and c.age_cache > float(r["age_above"][0]):
		m *= float(r["age_above"][1])
	if r.has("season"):
		m *= float(r["season"].get(LifeClock.season_label(now_unix), 1.0))
	if r.has("weather"):
		m *= float(r["weather"].get(UtilityAI.weather, 1.0))
	var st: Dictionary = state(c)
	if r.has("sweets"):
		m *= 1.0 + float(r["sweets"]) * float(_recent(st.get("sweets", []), now_unix, 48.0 * 3600.0))
	if r.has("no_brush_h"):
		var since: float = now_unix - float(st.get("last_brush", now_unix))
		if since > float(r["no_brush_h"][0]) * 3600.0:
			m *= float(r["no_brush_h"][1])
	return m


static func _recent(times: Array, now_unix: float, window: float) -> int:
	var n: int = 0
	for t in times:
		if now_unix - float(t) <= window:
			n += 1
	return n


static func start(c: CharacterData, id: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var d: Dictionary = def(id)
	if d.is_empty() or has(c, id):
		return {}
	var sev_range: Array = d.get("severity", [1, 1])
	var sev: int = rng.randi_range(int(sev_range[0]), int(sev_range[1]))
	var dur: Array = d.get("duration_h", [6, 12])
	var total: float = rng.randf_range(float(dur[0]), float(dur[1])) * 3600.0 * (0.8 + 0.2 * sev)
	var cond: Dictionary = {"id": id, "severity": sev, "left": total, "total": total, "started": now_unix, "treated": []}
	active(c).append(cond)
	var hist: Array = state(c).get("history", [])
	hist.append({"id": id, "started": now_unix, "ended": 0.0})
	while hist.size() > 30:
		hist.remove_at(0)
	state(c)["history"] = hist
	MemorySystem.add(c, "health", id, -0.35, 0.55, now_unix)
	Progress.bump(c, "illnesses")
	return cond


static func _recover(c: CharacterData, cond: Dictionary, now_unix: float) -> Dictionary:
	var hist: Array = state(c).get("history", [])
	for i in range(hist.size() - 1, -1, -1):
		if str(hist[i]["id"]) == str(cond["id"]) and float(hist[i].get("ended", 0.0)) == 0.0:
			hist[i]["ended"] = now_unix
			break
	MemorySystem.add(c, "health_recovered", str(cond["id"]), 0.35, 0.45, now_unix)
	Progress.bump(c, "recoveries")
	return {"event": "recovered", "id": str(cond["id"])}


## Tedavi: ilaç (eşya kimliği), "doctor", "clinic", "rest", "comfort". Kalan süre kısalır.
## Yardım ettiği durumların kimliklerini döndürür.
static func treat(c: CharacterData, kind: String) -> Array:
	var helped: Array = []
	for cond in active(c):
		var frac: float = float(def(str(cond["id"])).get("treat", {}).get(kind, 0.0))
		if frac <= 0.0:
			continue
		var treated: Array = cond.get("treated", [])
		# Aynı ilaç tekrar tekrar verilince etkisi azalır (aşırı ilaç işe yaramaz).
		var times: int = treated.count(kind)
		frac *= pow(0.4, times)
		cond["left"] = maxf(60.0, float(cond["left"]) * (1.0 - frac))
		treated.append(kind)
		cond["treated"] = treated
		helped.append(str(cond["id"]))
	return helped


## Hangi durumlar bu tedaviyle iyileşir? (UI ipucu için)
static func helps(c: CharacterData, kind: String) -> bool:
	for cond in active(c):
		if float(def(str(cond["id"])).get("treat", {}).get(kind, 0.0)) > 0.0:
			return true
	return false


# ---------------------------------------------------------------- olaylara bağlı başlangıçlar

## Oyuncunun verdiği yiyecek: tatlılar diş riskini, kısa sürede çok yemek mide ağrısını artırır.
static func on_eat(c: CharacterData, item_id: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var st: Dictionary = state(c)
	if bool(ItemDB.get_def(item_id).get("sweet", false)):
		var sw: Array = st.get("sweets", [])
		sw.append(now_unix)
		while sw.size() > 12:
			sw.remove_at(0)
		st["sweets"] = sw
	var eats: Array = st.get("eats", [])
	eats.append(now_unix)
	while eats.size() > 8:
		eats.remove_at(0)
	st["eats"] = eats
	if _recent(eats, now_unix, 5400.0) >= 4 and not has(c, "stomachache"):
		return start(c, "stomachache", now_unix, rng)
	return {}


## Karakter bir etkinliği bitirdi: diş fırçalama, bahçede düşme, uykuda dinlenme.
static func on_activity(c: CharacterData, id: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var st: Dictionary = state(c)
	match id:
		"brush_teeth":
			st["last_brush"] = now_unix
		"garden_play":
			var d: Dictionary = def("scrape")
			var p: float = float(d.get("fall_chance", 0.05)) * (1.0 + 0.5 * float(c.personality.get("spontaneity", 0.0)))
			if c.age_cache >= float(d.get("min_age", 2.0)) and rng.randf() < p:
				return start(c, "scrape", now_unix, rng)
		"sleep", "nap":
			treat(c, "rest")
		"pet_cuddle", "pet_play", "play_together", "relax_sofa":
			treat(c, "comfort")
	return {}


## Kısa sağlık özeti (doktor ekranı için).
static func summary(c: CharacterData) -> Array:
	var out: Array = []
	for cond in active(c):
		var d: Dictionary = def(str(cond["id"]))
		out.append({
			"id": str(cond["id"]), "label": str(d.get("label", "")), "icon": str(d.get("icon", "")),
			"severity": int(cond["severity"]), "hours_left": float(cond["left"]) / 3600.0,
			"category": str(d.get("category", "")), "note": str(d.get("note", "")),
			"lines": d.get("lines", []),
		})
	return out
