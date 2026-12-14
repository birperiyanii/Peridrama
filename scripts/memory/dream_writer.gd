class_name DreamWriter
extends RefCounted
## Rüyalar (data/configurations/dreams.json). Her gece en fazla bir rüya.
## Türler: gündelik (günün etkinlikleri), duygu (baskın duygunun sembolü), anı (eski, güçlü bir anı),
## hayal (etkin bir istek), kâbus (kaygı, hastalık, fırtına), fantastik, tekrar eden.
## Rüya yaşanmamış olayları "olmuş" gibi anlatmaz; açıkça rüya olarak yazılır ve geleceği haber vermez.


static func cfg() -> Dictionary:
	return PConfig.load_json("res://data/configurations/dreams.json")


static func kind_label(kind: String) -> String:
	return str(cfg().get("kind_labels", {}).get(kind, kind))


## Bu gece zaten rüya görüldü mü?
static func dreamt_today(c: CharacterData, now_unix: float) -> bool:
	if c.dreams.is_empty():
		return false
	return str(c.dreams.back().get("date", "")) == LifeClock.local_date_key(now_unix)


static func generate(c: CharacterData, rng: RandomNumberGenerator, now_unix: float, storm: bool = false) -> Dictionary:
	var d: Dictionary = cfg()
	var options: Array = []      # [ağırlık, tür, cümle, tema]
	# gündelik: son 24 saatin etkinlikleri
	var acts: Array = MemorySystem.in_window(c, now_unix - 86400.0, now_unix, "activity")
	for m in acts:
		var a: String = str(m["activity"])
		if d.get("activity", {}).has(a) and not RoomActivity.is_sleeping(a):
			options.append([0.5 + float(m.get("intensity", 0.3)), "daily", _fill(str(d["activity"][a]), c, rng), "act:" + a])
	# duygu
	var emo: String = EmotionSystem.dominant(c)
	if d.get("emotion", {}).has(emo):
		options.append([0.6 + float(c.emotions.get(emo, 0.0)), "emotion", str(d["emotion"][emo]), "emo:" + emo])
	# anı: en az iki gün önceki güçlü bir anı
	var best_old: Dictionary = {}
	for m in c.memories:
		if now_unix - float(m["t"]) > 2.0 * 86400.0 and str(m["type"]) == "activity" and d.get("activity", {}).has(str(m["activity"])):
			if best_old.is_empty() or float(m["intensity"]) > float(best_old["intensity"]):
				best_old = m
	if not best_old.is_empty():
		options.append([0.5, "memory", str(d.get("memory_lead", "")) + " " + _fill(str(d["activity"][str(best_old["activity"])]), c, rng), "mem:" + str(best_old["activity"])])
	# hayal: etkin istek
	for des in DesireSystem.active(c, now_unix):
		var a2: String = str(des["activity"])
		if d.get("activity", {}).has(a2):
			options.append([0.4 + float(des["strength"]), "wish", str(d.get("wish_lead", "")) + " " + _fill(str(d["activity"][a2]), c, rng), "wish:" + a2])
	# kâbus: kaygı, hastalık ya da fırtına
	var fear: float = float(c.emotions.get("anxiety", 0.0)) + (0.4 if HealthSystem.is_sick(c) else 0.0) + (0.4 if storm else 0.0)
	if fear > 0.45:
		var nm: Array = d.get("nightmare", [])
		var i: int = rng.randi() % maxi(1, nm.size())
		options.append([fear * 1.5, "nightmare", str(nm[i]) if not nm.is_empty() else "", "night:%d" % i])
	# fantastik
	var fa: Array = d.get("fantasy", [])
	if not fa.is_empty():
		var j: int = rng.randi() % fa.size()
		options.append([0.45, "fantasy", str(fa[j]), "fan:%d" % j])
	if options.is_empty():
		return {}
	var pick: Array = _weighted(options, rng)
	var kind: String = str(pick[1])
	var body: String = str(pick[2])
	var theme: String = str(pick[3])
	# tekrar eden rüya: aynı tema daha önce en az iki kez görüldüyse
	var seen: int = 0
	for old in c.dreams:
		if str(old.get("theme", "")) == theme:
			seen += 1
	var text: String
	var openers: Array = d.get("openers", ["Rüyamda"])
	if seen >= 2:
		kind = "recurring"
		text = "%s %s." % [str(d.get("recurring_lead", "")), body]
	elif kind == "memory" or kind == "wish":
		text = body + "."
	else:
		text = "%s %s." % [str(openers[rng.randi() % openers.size()]), body]
	var ends: Array = d.get("endings", {}).get(kind, [])
	if not ends.is_empty():
		text += " " + str(ends[rng.randi() % ends.size()])
	var dream: Dictionary = {
		"t": now_unix, "date": LifeClock.local_date_key(now_unix), "kind": kind, "text": text, "theme": theme,
	}
	c.dreams.append(dream)
	while c.dreams.size() > int(d.get("keep", 40)):
		c.dreams.remove_at(0)
	Progress.bump(c, "dreams")
	if kind == "nightmare":
		Progress.bump(c, "nightmares")
	return dream


static func _fill(text: String, c: CharacterData, rng: RandomNumberGenerator) -> String:
	if text.find("{pet}") < 0:
		return text
	var pet_name: String = "minik dostum"
	if not c.pets.is_empty():
		pet_name = str(c.pets[rng.randi() % c.pets.size()].get("name", pet_name))
	return text.replace("{pet}", pet_name)


static func _weighted(options: Array, rng: RandomNumberGenerator) -> Array:
	var total: float = 0.0
	for o in options:
		total += float(o[0])
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	for o in options:
		acc += float(o[0])
		if roll <= acc:
			return o
	return options.back()


## Rüyanın ilk cümlesi (sabah konuşma balonu için kısa hâli).
static func short_text(dream: Dictionary) -> String:
	var t: String = str(dream.get("text", ""))
	var dot: int = t.find(".")
	return t.substr(0, dot + 1) if dot > 0 else t
