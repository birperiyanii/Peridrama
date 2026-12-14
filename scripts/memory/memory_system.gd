class_name MemorySystem
extends RefCounted
## Hafıza: karakterin yaşadığı ve hatırladığı olaylar.
## Her anı aynı derecede kalıcı değildir; duygusal yoğunluğu yüksek olanlar daha uzun
## hatırlanır (salience = intensity * zamanla azalan çarpan).


static func add(
	c: CharacterData,
	type: String,
	activity: String,
	valence: float,
	intensity: float,
	now_unix: float
) -> Dictionary:
	var m: Dictionary = {
		"id": c.next_memory_id,
		"t": now_unix,
		"type": type,
		"activity": activity,
		"valence": clampf(valence, -1.0, 1.0),
		"intensity": clampf(intensity, 0.0, 1.0),
	}
	c.next_memory_id += 1
	c.memories.append(m)
	_trim(c, now_unix)
	return m


static func salience(m: Dictionary, now_unix: float) -> float:
	var half_life_days: float = float(PConfig.simulation()["memory"]["half_life_days"])
	var age_days: float = maxf(0.0, (now_unix - float(m["t"])) / 86400.0)
	return float(m["intensity"]) * pow(0.5, age_days / half_life_days)


## Bir aktiviteye ait geçmiş deneyimlerin ağırlıklı ortalama değeri (-1..1).
## Az veri varken sıfıra doğru çekilir.
static func preference(c: CharacterData, activity: String, now_unix: float) -> float:
	var weighted: float = 0.0
	var total_w: float = 0.0
	for m in c.memories:
		if m["type"] == "activity" and m["activity"] == activity:
			var w: float = salience(m, now_unix)
			weighted += float(m["valence"]) * w
			total_w += w
	return clampf(weighted / (total_w + 1.0), -1.0, 1.0)


static func in_window(c: CharacterData, from_unix: float, to_unix: float, type_prefix: String = "") -> Array:
	var out: Array = []
	for m in c.memories:
		var t: float = float(m["t"])
		if t >= from_unix and t <= to_unix:
			if type_prefix == "" or str(m["type"]).begins_with(type_prefix):
				out.append(m)
	return out


static func _trim(c: CharacterData, now_unix: float) -> void:
	var max_items: int = int(PConfig.simulation()["memory"]["max_items"])
	while c.memories.size() > max_items:
		var worst_i: int = 0
		var worst: float = INF
		for i in c.memories.size():
			var s: float = salience(c.memories[i], now_unix)
			if s < worst:
				worst = s
				worst_i = i
		c.memories.remove_at(worst_i)
