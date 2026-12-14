class_name Weather
extends RefCounted
## Hava durumu: mevsime göre olasılıklarla, her 6 saatlik dilim için tarihten türetilir
## (aynı gün herkes için aynı; internet gerekmez). Tür + sıcaklık döndürür.

const PATH := "res://data/configurations/weather.json"


static func at(now_unix: float) -> Dictionary:
	var cfg: Dictionary = PConfig.load_json(PATH)
	var season: String = LifeClock.season_label(now_unix)
	var block_h: int = int(cfg.get("block_hours", 6))
	var d: Dictionary = LifeClock.local_datetime(now_unix)
	var block: int = int(d["hour"]) / block_h
	var seed_text: String = "%s-%d" % [LifeClock.local_date_key(now_unix), block]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	var sc: Dictionary = cfg["seasons"].get(season, {})
	var kinds: Dictionary = sc.get("kinds", {"sunny": 1})
	var total: float = 0.0
	for k in kinds.keys():
		total += float(kinds[k])
	var roll: float = rng.randf() * total
	var kind: String = "sunny"
	var acc: float = 0.0
	for k in kinds.keys():
		acc += float(kinds[k])
		if roll <= acc:
			kind = str(k)
			break
	var tr: Array = sc.get("temp", [10, 20])
	var temp: int = rng.randi_range(int(tr[0]), int(tr[1]))
	return {"kind": kind, "temp": temp, "season": season,
		"label": str(cfg.get("labels", {}).get(kind, kind))}


static func icon(kind: String) -> String:
	return "res://assets/ui/weather_%s.svg" % kind
