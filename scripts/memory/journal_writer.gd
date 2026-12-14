class_name JournalWriter
extends RefCounted
## Karakterin günlüğünü yerel şablon sistemiyle üretir (LLM/internet yok).
## Çeşitlilik: son girişlerde kullanılan şablonlar tekrar seçilmez; metin
## baskın duygudan, anılardan, kişilikten ve oyuncuyla yaşananlardan kurulur.

const RECENT_ENTRIES_FOR_VARIETY := 8


static func generate(
	c: CharacterData,
	rng: RandomNumberGenerator,
	from_unix: float,
	to_unix: float,
	kind: String = "day",
	away_sec: float = 0.0
) -> Dictionary:
	var tpl: Dictionary = PConfig.journal()
	var used_recent: Array = _recent_template_ids(c)
	var used_now: Array = []
	var parts := PackedStringArray()

	var dom: String = EmotionSystem.dominant(c)
	var adj_list: Array = (tpl["mood_adj"] as Dictionary).get(dom, ["iyi"])
	var adj: String = str(adj_list[rng.randi() % adj_list.size()])

	# 1) Açılış: baskın duyguya göre
	var opener_options: Array = (tpl["openers"] as Dictionary).get(dom, [])
	var opener: Dictionary = _pick(opener_options, rng, used_recent, used_now)
	if not opener.is_empty():
		parts.append(str(opener["text"]).replace("{mood_adj}", adj))

	# 2) Yokluk notu
	if kind == "away":
		var bucket: String = "away_short"
		if away_sec > 86400.0:
			bucket = "away_long"
		elif away_sec > 8.0 * 3600.0:
			bucket = "away_mid"
		var away_line: Dictionary = _pick(tpl.get(bucket, []), rng, used_recent, used_now)
		if not away_line.is_empty():
			parts.append(str(away_line["text"]))

	# 3) Gün içinde olanlar: en belirgin anılar (farklı aktiviteler)
	var acts: Array = MemorySystem.in_window(c, from_unix, to_unix, "activity")
	acts.sort_custom(_salience_desc.bind(to_unix))
	var seen: Dictionary = {}
	var count: int = 0
	for m in acts:
		var act: String = str(m["activity"])
		if seen.has(act) or count >= 3:
			continue
		seen[act] = true
		var options: Array = (tpl["events"] as Dictionary).get(act, [])
		var line: Dictionary = _pick(options, rng, used_recent, used_now)
		if line.is_empty():
			continue
		var sentence: String = str(line["text"])
		var valence: float = float(m["valence"])
		if valence < -0.2:
			var neg: Dictionary = _pick(tpl["tail_neg"], rng, used_recent, used_now)
			if not neg.is_empty():
				sentence += " " + str(neg["text"])
		elif valence > 0.5 and rng.randf() < 0.5:
			var pos: Dictionary = _pick(tpl["tail_pos"], rng, used_recent, used_now)
			if not pos.is_empty():
				sentence += " " + str(pos["text"])
		parts.append(sentence)
		count += 1

	# 4) Oyuncuyla yaşanan en son olay
	var player_mems: Array = MemorySystem.in_window(c, from_unix, to_unix, "player_")
	if not player_mems.is_empty():
		var last: Dictionary = player_mems[player_mems.size() - 1]
		var p_options: Array = (tpl["player"] as Dictionary).get(str(last["type"]), [])
		var p_line: Dictionary = _pick(p_options, rng, used_recent, used_now)
		if not p_line.is_empty():
			parts.append(str(p_line["text"]))

	# 5) Kişiliğe bağlı yansıma
	var eligible: Array = []
	for r in tpl["reflections"]:
		if _reflection_matches(r, c):
			eligible.append(r)
	var reflection: Dictionary = _pick(eligible, rng, used_recent, used_now)
	if not reflection.is_empty():
		parts.append(str(reflection["text"]))

	# 6) Kapanış
	var closer: Dictionary = _pick(tpl["closers"], rng, used_recent, used_now)
	if not closer.is_empty():
		parts.append(str(closer["text"]))

	return {
		"id": "j%d" % (c.journal.size() + 1),
		"t": to_unix,
		"date": LifeClock.local_date_key(to_unix),
		"kind": kind,
		"text": " ".join(parts),
		"tpl": used_now,
	}


static func _salience_desc(a: Dictionary, b: Dictionary, now_unix: float) -> bool:
	return MemorySystem.salience(a, now_unix) > MemorySystem.salience(b, now_unix)


static func _reflection_matches(r: Dictionary, c: CharacterData) -> bool:
	if not r.has("axis"):
		return true
	var v: float = float(c.personality.get(r["axis"], 0.0))
	if r.has("min") and v < float(r["min"]):
		return false
	if r.has("max") and v > float(r["max"]):
		return false
	return true


static func _recent_template_ids(c: CharacterData) -> Array:
	var ids: Array = []
	var start: int = maxi(0, c.journal.size() - RECENT_ENTRIES_FOR_VARIETY)
	for i in range(start, c.journal.size()):
		for t in c.journal[i].get("tpl", []):
			ids.append(t)
	return ids


## Yakın zamanda kullanılmamış bir şablon seçer; hepsi kullanılmışsa tümünden seçer.
static func _pick(options: Array, rng: RandomNumberGenerator, used_recent: Array, used_now: Array) -> Dictionary:
	if options.is_empty():
		return {}
	var fresh: Array = []
	for o in options:
		if not used_recent.has(o["id"]) and not used_now.has(o["id"]):
			fresh.append(o)
	var pool: Array = fresh if not fresh.is_empty() else options
	var chosen: Dictionary = pool[rng.randi() % pool.size()]
	used_now.append(chosen["id"])
	return chosen
