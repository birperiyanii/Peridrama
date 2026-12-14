class_name NeedsSystem
extends RefCounted
## İhtiyaç sistemi. Değerler 0..100 (100 = tam karşılanmış).
## Sağlık türetilmiş bir ihtiyaçtır: diğer ihtiyaçlar uzun süre kötüyse yavaşça düşer.


static func need_ids() -> Array:
	return PConfig.simulation()["needs"].keys()


static func label(id: String) -> String:
	return str(PConfig.simulation()["needs"].get(id, {}).get("label", id))


static func initial_needs() -> Dictionary:
	var out: Dictionary = {}
	for id in need_ids():
		out[id] = 100.0 if id == "health" else 85.0
	return out


## 0 (ihtiyaç yok) .. 1 (çok acil). Eğri üstel: küçük eksikler az, büyükler çok acil.
static func urgency(value: float) -> float:
	var exponent: float = float(PConfig.simulation()["utility"]["urgency_exponent"])
	return pow(clampf((100.0 - value) / 100.0, 0.0, 1.0), exponent)


static func average(c: CharacterData) -> float:
	var total: float = 0.0
	var count: int = 0
	for id in c.needs.keys():
		total += float(c.needs[id])
		count += 1
	return total / float(maxi(1, count))


static func max_urgency(c: CharacterData) -> float:
	var best: float = 0.0
	for id in c.needs.keys():
		best = maxf(best, urgency(float(c.needs[id])))
	return best


static func tick(c: CharacterData, dt_sec: float, offline: bool = false) -> void:
	var cfg: Dictionary = PConfig.simulation()
	var needs_cfg: Dictionary = cfg["needs"]
	var hours: float = dt_sec / 3600.0
	var floor_value: float = 0.0
	if offline:
		floor_value = float(cfg["offline"]["need_floor"])
	for id in needs_cfg.keys():
		if id == "health":
			continue
		var decay: float = float(needs_cfg[id]["decay_per_hour"]) * hours * _rate_multiplier(c, id)
		var current: float = float(c.needs.get(id, 85.0))
		# Çevrimdışıyken taban değerin altına inmez; zaten altındaysa daha da düşmez.
		var lowest: float = minf(current, floor_value)
		c.needs[id] = clampf(maxf(lowest, current - decay), 0.0, 100.0)
	_update_health(c, hours, offline)


static func apply_effects(c: CharacterData, effects: Dictionary, factor: float = 1.0) -> void:
	for id in effects.keys():
		if c.needs.has(id):
			c.needs[id] = clampf(float(c.needs[id]) + float(effects[id]) * factor, 0.0, 100.0)


static func _rate_multiplier(c: CharacterData, id: String) -> float:
	match id:
		"social":
			return clampf(1.0 + 0.5 * float(c.personality.get("extraversion", 0.0)), 0.5, 1.5)
		"fun":
			return clampf(1.0 + 0.4 * float(c.personality.get("curiosity", 0.0)), 0.6, 1.4)
		_:
			return 1.0


static func _update_health(c: CharacterData, hours: float, offline: bool) -> void:
	var hcfg: Dictionary = PConfig.simulation()["health"]
	var body_avg: float = (
		float(c.needs.get("hunger", 100.0))
		+ float(c.needs.get("energy", 100.0))
		+ float(c.needs.get("hygiene", 100.0))
	) / 3.0
	var current: float = float(c.needs.get("health", 100.0))
	var delta: float = 0.0
	if body_avg < float(hcfg["stress_below"]):
		var severity: float = (float(hcfg["stress_below"]) - body_avg) / float(hcfg["stress_below"])
		delta = -float(hcfg["drop_per_hour"]) * severity * hours
	elif current < body_avg:
		delta = minf(body_avg - current, float(hcfg["recover_per_hour"]) * hours)
	var result: float = clampf(current + delta, 0.0, 100.0)
	if offline:
		# Yokluk ağır cezalandırılmaz: sağlık çevrimdışıyken tabanın altına inmez.
		var health_floor: float = float(PConfig.simulation()["offline"]["health_floor"])
		result = maxf(minf(current, health_floor), result)
	c.needs["health"] = result
