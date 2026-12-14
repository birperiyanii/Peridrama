class_name UtilityAI
extends RefCounted
## Utility AI: karakterin hangi davranışı seçeceğini belirler.
## Skor bileşenleri: ihtiyaç, istek, kişilik, duygu, hafıza, alışkanlık, günün saati.
## Hava durumu (GameState ayarlar; testlerde varsayılan "sunny").
## Seçim "en yüksek skor" değil, sıcaklık (temperature) kontrollü olasılıksal seçimdir;
## böylece karakter her zaman en verimli davranışı seçmek zorunda kalmaz.


static var weather: String = "sunny"


static func weather_bonus(def: Dictionary) -> float:
	return float(def.get("weather_pref", {}).get(weather, 0.0))


static func hour_bonus(def: Dictionary, hour: float) -> float:
	var total: float = 0.0
	for entry in def.get("hour_pref", []):
		var s: float = float(entry[0])
		var e: float = float(entry[1])
		var b: float = float(entry[2])
		var inside: bool = (hour >= s and hour < e) if s <= e else (hour >= s or hour < e)
		if inside:
			total += b
	return total


## Her aktivite için {total, need, desire, personality, emotion, memory, habit, time} döndürür.
static func score_all(c: CharacterData, hour: float, now_unix: float) -> Dictionary:
	var w: Dictionary = PConfig.simulation()["utility"]
	var out: Dictionary = {}
	var active_desires: Array = DesireSystem.active(c, now_unix)
	var spont: float = float(c.personality.get("spontaneity", 0.0))
	for id in ActivityDB.ids():
		var def: Dictionary = ActivityDB.get_def(id)
		if not ActivityDB.is_eligible(c, id):
			out[id] = {"total": float(w["ineligible_score"]), "eligible": false}
			continue
		var need_part: float = 0.0
		var drivers: Dictionary = def.get("drivers", {})
		for need_id in drivers.keys():
			need_part += float(drivers[need_id]) * NeedsSystem.urgency(float(c.needs.get(need_id, 100.0)))
		need_part *= float(w["need_weight"])

		var desire_part: float = 0.0
		for d in active_desires:
			if d["activity"] == id:
				desire_part += float(d["strength"])
		desire_part *= float(w["desire_weight"])

		var pers_part: float = ActivityDB.affinity(c, id) * float(w["personality_weight"])

		var emo_part: float = 0.0
		var pull: Dictionary = def.get("emotion_pull", {})
		for e in pull.keys():
			emo_part += float(c.emotions.get(e, 0.0)) * float(pull[e])
		emo_part *= float(w["emotion_weight"])

		var mem_part: float = MemorySystem.preference(c, id, now_unix) * float(w["memory_weight"])

		var habit_n: float = minf(float(c.habits.get(id, 0.0)), 20.0) / 20.0
		var habit_part: float = habit_n * (0.5 - 0.5 * spont) * float(w["habit_weight"])

		var time_part: float = hour_bonus(def, hour) + weather_bonus(def)
		var repeat_part: float = 0.0
		if id == c.last_activity:
			repeat_part = -float(w["repeat_penalty"])
		var base: float = float(def.get("base", 0.0))

		out[id] = {
			"total": need_part + desire_part + pers_part + emo_part + mem_part
				+ habit_part + time_part + repeat_part + base,
			"need": need_part, "desire": desire_part, "personality": pers_part,
			"emotion": emo_part, "memory": mem_part, "habit": habit_part,
			"time": time_part, "eligible": true,
		}
	return out


## Sıcaklık kontrollü (softmax) seçim. {activity, scores} döndürür.
static func choose(c: CharacterData, rng: RandomNumberGenerator, hour: float, now_unix: float) -> Dictionary:
	var scores: Dictionary = score_all(c, hour, now_unix)
	var temperature: float = float(PConfig.simulation()["utility"]["temperature"])
	var best: float = -INF
	for id in scores.keys():
		if not ActivityDB.player_only(str(id)):
			best = maxf(best, float(scores[id]["total"]))
	var ids: Array = scores.keys()
	var weights: Array = []
	var total: float = 0.0
	for id in ids:
		var wgt: float = exp((float(scores[id]["total"]) - best) / temperature)
		if ActivityDB.player_only(str(id)):
			wgt = 0.0
		weights.append(wgt)
		total += wgt
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	var picked: String = str(ids[ids.size() - 1])
	for i in ids.size():
		acc += float(weights[i])
		if roll <= acc:
			picked = str(ids[i])
			break
	return {"activity": picked, "scores": scores}


## Oyuncunun önerisini değerlendirir: "accepted" | "refused" | "postponed" | "undecided".
## Karar; bağ (güven/sevgi), önerinin karakterin kendi tercihine göre ne kadar geride
## kaldığı ve rahatsızlık (ısrar) düzeyine bağlıdır.
static func evaluate_suggestion(
	c: CharacterData,
	activity_id: String,
	rng: RandomNumberGenerator,
	hour: float,
	now_unix: float
) -> Dictionary:
	var s: Dictionary = PConfig.simulation()["suggestion"]
	var scores: Dictionary = score_all(c, hour, now_unix)
	var best: float = -INF
	for id in scores.keys():
		if id != "idle":
			best = maxf(best, float(scores[id]["total"]))
	var suggested: float = float(scores[activity_id]["total"]) if scores.has(activity_id) else -INF
	var gap: float = maxf(0.0, best - suggested)
	var dims: Dictionary = c.bond()
	var bond: float = 0.5 * float(dims.get("trust", 0.0)) + 0.3 * float(dims.get("affection", 0.0))
	var annoyance: float = float(dims.get("annoyance", 0.0))
	var x: float = (
		bond * float(s["bond_weight"])
		- gap * float(s["gap_weight"])
		- annoyance * float(s["annoyance_weight"])
		+ float(s["bias"])
	)
	var accept_p: float = 1.0 / (1.0 + exp(-x * float(s["logistic_scale"])))
	var result: String = "refused"
	if rng.randf() < accept_p:
		result = "accepted"
	else:
		var decisiveness: float = float(c.personality.get("decisiveness", 0.0))
		var undecided_p: float = clampf(0.25 - 0.2 * decisiveness, 0.05, 0.45)
		var r2: float = rng.randf()
		if r2 < undecided_p:
			result = "undecided"
		elif r2 < 0.55 and suggested > 0.5 * best and suggested > 0.0:
			result = "postponed"
	return {"result": result, "chance": accept_p}
