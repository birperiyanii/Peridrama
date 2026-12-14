class_name LifeEnd
extends RefCounted
## Yaşamın sonu. Yaşam süresi bir ölüm tarihi değildir: yaşlılıkta, yaşa göre artan küçük bir
## olasılıkla "son dönem" başlar; bakım iyiyse olasılık düşer, kronik rahatsızlık varsa artar.
## Son dönem ani değildir: en az final_min_hours sürer, oyuncuya haber verilir (notice_shown) ve
## oyuncu haberi görmeden yaşam sona ermez. Zamansız Yaşam'da yaşlanma durdurulduysa risk yoktur.
##
## Durum c.life_end: {phase: ""|"final"|"ended", since, notice_shown, ended_at, acc}

const PATH := "res://data/configurations/life_end.json"


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func phase(c: CharacterData) -> String:
	return str(c.life_end.get("phase", ""))


static func is_final(c: CharacterData) -> bool:
	return phase(c) == "final"


static func has_ended(c: CharacterData) -> bool:
	return phase(c) == "ended"


## Yaşa göre günlük olasılık (tablodan doğrusal ara değer).
static func hazard_per_day(age: float) -> float:
	var table: Array = cfg().get("hazard_per_day", [])
	if table.is_empty() or age < float(table[0][0]):
		return 0.0
	for i in range(1, table.size()):
		var a0: float = float(table[i - 1][0])
		var a1: float = float(table[i][0])
		if age <= a1:
			var f: float = (age - a0) / maxf(0.001, a1 - a0)
			return lerpf(float(table[i - 1][1]), float(table[i][1]), f)
	return float(table.back()[1])


## Bakım ve sağlık çarpanı.
static func care_factor(c: CharacterData) -> float:
	var k: Dictionary = cfg().get("care", {})
	var avg: float = (float(c.needs.get("hunger", 80.0)) + float(c.needs.get("energy", 80.0))
		+ float(c.needs.get("hygiene", 80.0)) + float(c.needs.get("health", 80.0))) / 4.0
	var m: float = 1.0
	if avg >= float(k.get("good_above", 60.0)):
		m = float(k.get("good", 0.6))
	elif avg < float(k.get("bad_below", 35.0)):
		m = float(k.get("bad", 1.8))
	if not HealthSystem.state(c).get("traits", []).is_empty():
		m *= float(cfg().get("chronic_factor", 1.3))
	return m


## dt saniye ilerletir. Olay: "" | "final_started" | "ended".
static func tick(c: CharacterData, dt: float, now_unix: float, rng: RandomNumberGenerator, offline: bool = false) -> String:
	if has_ended(c) or c.aging_paused:
		return ""
	if c.age_cache < float(cfg().get("min_age", 60.0)) and not is_final(c):
		return ""
	var le: Dictionary = c.life_end
	if is_final(c):
		# Son dönemde karakter daha çabuk yorulur, daha çok dinlenir.
		var extra: float = (float(cfg().get("final_energy_decay", 1.5)) - 1.0) * 4.0 * dt / 3600.0
		c.needs["energy"] = clampf(float(c.needs.get("energy", 80.0)) - extra, 20.0 if offline else 0.0, 100.0)
	le["acc"] = float(le.get("acc", 0.0)) + dt
	var every: float = float(cfg().get("check_every_sec", 3600.0))
	if float(le["acc"]) < every:
		return ""
	var span: float = float(le["acc"])
	le["acc"] = 0.0
	if not is_final(c):
		var p: float = hazard_per_day(c.age_cache) * care_factor(c) * span / 86400.0
		if rng.randf() < p:
			start_final(c, now_unix)
			return "final_started"
		return ""
	# Son dönem: en az final_min_hours geçmeli ve oyuncu haberi görmüş olmalı.
	if not bool(le.get("notice_shown", false)):
		return ""
	if now_unix - float(le.get("since", now_unix)) < float(cfg().get("final_min_hours", 24.0)) * 3600.0:
		return ""
	var hours: float = span / 3600.0
	if rng.randf() < 1.0 - pow(1.0 - float(cfg().get("final_end_chance_per_hour", 0.05)), hours):
		le["phase"] = "ended"
		le["ended_at"] = now_unix
		return "ended"
	return ""


static func start_final(c: CharacterData, now_unix: float) -> void:
	c.life_end = {"phase": "final", "since": now_unix, "notice_shown": false, "acc": 0.0}
	MemorySystem.add(c, "life_event", "final_days", 0.2, 0.9, now_unix)


static func mark_notice_shown(c: CharacterData) -> void:
	if is_final(c):
		c.life_end["notice_shown"] = true


# ---------------------------------------------------------------- evcil hayvanlar

## Ömrünü tamamlamış hayvanlar için son dönem ve veda. Ayrılan hayvanları döndürür.
static func tick_pets(c: CharacterData, dt: float, now_unix: float, rng: RandomNumberGenerator) -> Array:
	var pcfg: Dictionary = cfg().get("pets", {})
	var gone: Array = []
	var keep: Array = []
	for p in c.pets:
		var frac: float = PetSim.age_fraction(p, now_unix)
		var passed: bool = false
		if frac >= 1.0:
			if not p.has("final_since"):
				var hz: float = float(pcfg.get("hazard_per_day_after_life", 0.25)) * dt / 86400.0
				if rng.randf() < hz:
					p["final_since"] = now_unix
			elif now_unix - float(p["final_since"]) >= float(pcfg.get("final_min_hours", 12.0)) * 3600.0:
				var ph: float = 1.0 - pow(1.0 - float(pcfg.get("final_end_chance_per_hour", 0.08)), dt / 3600.0)
				passed = rng.randf() < ph
		if passed:
			gone.append(p)
		else:
			keep.append(p)
	for p in gone:
		c.pet_memorial.append({
			"name": str(p.get("name", "")), "species": str(p.get("species", "")),
			"born": float(p.get("born", 0.0)), "adopted": float(p.get("adopted", 0.0)), "passed": now_unix,
			"memories": p.get("memories", []), "stats": p.get("stats", {}),
		})
		MemorySystem.add(c, "life_event", "pet_lost", -0.7, 0.95, now_unix)
		EmotionSystem.impulse(c, "sadness", 0.4)
		EmotionSystem.impulse(c, "loneliness", 0.2)
		var rel_id: String = PetSim.rel_id(p)
		if c.relationships.has(rel_id):
			c.relationships[rel_id]["roles"] = ["memorial"]
	if not gone.is_empty():
		c.pets = keep
	return gone
