class_name DesireSystem
extends RefCounted
## İstekler ihtiyaçlardan BAĞIMSIZ üretilir: karakter aç değilken de bir şey
## atıştırmak, yorgun değilken de kitap okumak isteyebilir. Üretim kişilik
## yakınlığına ve aktivitenin istek ağırlığına bağlıdır, ihtiyaç değerlerine değil.


## Süresi dolan istekleri temizler ve etkin olanları döndürür.
static func active(c: CharacterData, now_unix: float) -> Array:
	var kept: Array = []
	for d in c.desires:
		if float(d["expires"]) > now_unix:
			kept.append(d)
	c.desires = kept
	return kept


## Gerekirse yeni istek üretir; üretilen isteği (yoksa boş sözlük) döndürür.
static func tick(c: CharacterData, rng: RandomNumberGenerator, dt_sec: float, now_unix: float) -> Dictionary:
	var cfg: Dictionary = PConfig.simulation()["desire"]
	var current: Array = active(c, now_unix)
	if current.size() >= int(cfg["max_active"]):
		return {}
	var chance: float = clampf(float(cfg["rate_per_hour"]) * dt_sec / 3600.0, 0.0, 0.9)
	if rng.randf() >= chance:
		return {}
	return _create(c, rng, now_unix, cfg)


static func _create(c: CharacterData, rng: RandomNumberGenerator, now_unix: float, cfg: Dictionary) -> Dictionary:
	var candidates: Array = []
	var weights: Array = []
	for id in ActivityDB.ids():
		if id == "idle":
			continue
		var already: bool = false
		for d in c.desires:
			if d["activity"] == id:
				already = true
		if already:
			continue
		var def: Dictionary = ActivityDB.get_def(id)
		# İstek ihtiyaçtan bağımsızdır ama imkânsız olamaz: yaşa uygun olmalı, hayvan gerektiriyorsa hayvan olmalı.
		if not ActivityDB.age_ok(id, c.age_cache):
			continue
		if def.has("requires_pet") and not PetSim.matches(c, def["requires_pet"]):
			continue
		var w: float = maxf(0.05, float(def.get("desire_weight", 0.5)) + 0.8 * ActivityDB.affinity(c, id))
		candidates.append(id)
		weights.append(w)
	if candidates.is_empty():
		return {}
	var picked: String = candidates[_weighted_index(weights, rng)]
	var desire: Dictionary = {
		"activity": picked,
		"strength": rng.randf_range(0.35, 0.9),
		"created": now_unix,
		"expires": now_unix + rng.randf_range(float(cfg["ttl_min_sec"]), float(cfg["ttl_max_sec"])),
	}
	c.desires.append(desire)
	return desire


static func add_desire(c: CharacterData, activity: String, strength: float, ttl_sec: float, now_unix: float) -> void:
	for d in c.desires:
		if d["activity"] == activity:
			d["strength"] = maxf(float(d["strength"]), strength)
			d["expires"] = maxf(float(d["expires"]), now_unix + ttl_sec)
			return
	c.desires.append({
		"activity": activity,
		"strength": strength,
		"created": now_unix,
		"expires": now_unix + ttl_sec,
	})


## İsteği gerçekleştirilen aktiviteye ait istekleri kaldırır.
static func fulfill(c: CharacterData, activity: String) -> void:
	var kept: Array = []
	for d in c.desires:
		if d["activity"] == activity:
			EmotionSystem.impulse(c, "happiness", 0.1 * float(d["strength"]))
		else:
			kept.append(d)
	c.desires = kept


static func _weighted_index(weights: Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for w in weights:
		total += float(w)
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	for i in weights.size():
		acc += float(weights[i])
		if roll <= acc:
			return i
	return weights.size() - 1
