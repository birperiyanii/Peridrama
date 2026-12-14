class_name Social
extends RefCounted
## Sosyal hayat: mahalledeki NPC'ler, arkadaşlık, romantik ilişki (yalnızca iki yetişkin arasında),
## birlikte yaşama (Birlikte Yaşam modu), mesajlar ve mahalle haberleri.
##
## İlişkiler iki taraflıdır: karakterin NPC'ye bakışı c.relationships["npc:<id>"] içinde, NPC'nin
## karaktere bakışı npc["view"] içinde ayrı tutulur. Her etkileşimde iki taraf da kendi kararını
## verir; zorla sevgi ya da affetme yoktur. NPC'ler oyuncu yokken de birbirleriyle arkadaş olur,
## tartışır, barışır; karakterle görüşmeyince yakınlık yavaşça azalır.
## Bu sınıf autoload'a ve sahneye bağımlı değildir.

const PATH := "res://data/configurations/npcs.json"


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func state(c: CharacterData) -> Dictionary:
	for k in ["messages", "news"]:
		if not c.social.has(k):
			c.social[k] = []
	return c.social


# ---------------------------------------------------------------- mahalle

## Karakterin mahallesini oluşturur (bir kez). Yaşıtlar, komşular ve yaşlı bir komşu.
static func generate_cast(c: CharacterData, now_unix: float, rng: RandomNumberGenerator) -> void:
	if not c.npcs.is_empty():
		return
	var names: Array = cfg().get("names", []).duplicate()
	var elders: Array = cfg().get("elder_names", []).duplicate()
	var skins: Array = ["#fbe3cf", "#f6d5b8", "#e0aa7e", "#b97f55", "#8d5a3b"]
	var hairs: Array = ["#2b1d18", "#4a3123", "#8a5a3b", "#d9b45a", "#a3472a"]
	var styles: Array = ["short", "long", "curly", "bun"]
	var shirts: Array = ["shirt_coral", "shirt_mint", "shirt_lavender", "shirt_sun", "shirt_sky", "shirt_cream"]
	var n: int = 0
	for group in cfg().get("cast", []):
		for i in int(group.get("count", 1)):
			var role: String = str(group["role"])
			var pool: Array = elders if role == "elder_neighbor" and not elders.is_empty() else names
			if pool.is_empty():
				pool = ["Komşu"]
			var nm: String = str(pool.pop_at(rng.randi() % pool.size()))
			var off: Array = group.get("offset", [0, 0])
			var personality: Dictionary = {}
			for axis in CharacterData.PERSONALITY_AXES:
				personality[axis] = clampf(rng.randfn(0.0, 0.4), -1.0, 1.0)
			var npc: Dictionary = {
				"id": "n%d_%04x" % [n, rng.randi() & 0xffff],
				"name": nm,
				"role": role,
				"offset": rng.randf_range(float(off[0]), float(off[1])),
				"appearance": {
					"skin_color": skins[rng.randi() % skins.size()], "hair_color": hairs[rng.randi() % hairs.size()],
					"hair_style": styles[rng.randi() % styles.size()], "shirt": shirts[rng.randi() % shirts.size()],
					"pattern": "", "accessory": "acc_glasses" if role == "elder_neighbor" else "",
				},
				"personality": personality,
				"view": Relationship.create(CharacterData.PLAYER_ID, Relationship.KIND_NPC, now_unix,
					{"trust": 0.2, "affection": 0.15, "familiarity": 0.05})["dims"],
				"mood": 0.6,
				"last_contact": now_unix,
				"pairs": {},
			}
			c.npcs.append(npc)
			var rel: Dictionary = c.relationship_with(npc_rel_id(npc), Relationship.KIND_NPC, now_unix)
			Relationship.add(rel, "familiarity", 0.05)
			n += 1


static func npc_rel_id(npc: Dictionary) -> String:
	return "npc:" + str(npc.get("id", ""))


static func find(c: CharacterData, npc_id: String) -> Dictionary:
	for npc in c.npcs:
		if str(npc.get("id", "")) == npc_id:
			return npc
	return {}


static func age_of(c: CharacterData, npc: Dictionary) -> float:
	return clampf(c.age_cache + float(npc.get("offset", 0.0)), 0.0, 80.0)


static func rel(c: CharacterData, npc: Dictionary) -> Dictionary:
	return c.relationship_with(npc_rel_id(npc), Relationship.KIND_NPC, float(npc.get("last_contact", 0.0)))


static func dims(c: CharacterData, npc: Dictionary) -> Dictionary:
	return rel(c, npc)["dims"]


static func has_role(c: CharacterData, npc: Dictionary, role: String) -> bool:
	return (rel(c, npc).get("roles", []) as Array).has(role)


static func set_role(c: CharacterData, npc: Dictionary, role: String, on: bool) -> void:
	var r: Dictionary = rel(c, npc)
	var roles: Array = r.get("roles", [])
	if on and not roles.has(role):
		roles.append(role)
	elif not on:
		roles.erase(role)
	r["roles"] = roles


## Görünen ilişki: sevgili, ev arkadaşı, küs, yakın arkadaş, arkadaş, tanıdık ya da komşu.
static func role_of(c: CharacterData, npc: Dictionary) -> String:
	if has_role(c, npc, "partner"):
		return "partner"
	if has_role(c, npc, "housemate"):
		return "housemate"
	if has_role(c, npc, "rival"):
		return "rival"
	var d: Dictionary = dims(c, npc)
	var warm: float = (float(d.get("affection", 0.0)) + float(d.get("closeness", 0.0))) / 2.0
	if warm >= 0.65:
		return "best_friend"
	if warm >= 0.32:
		return "friend"
	if float(d.get("familiarity", 0.0)) >= 0.15:
		return "acquaintance"
	return "neighbor" if str(npc.get("role", "")) != "peer" else "acquaintance"


static func role_label(role: String) -> String:
	return str(cfg().get("role_labels", {}).get(role, role))


static func partner(c: CharacterData) -> Dictionary:
	for npc in c.npcs:
		if has_role(c, npc, "partner"):
			return npc
	return {}


static func housemate(c: CharacterData) -> Dictionary:
	var id: String = str(state(c).get("housemate", ""))
	return find(c, id) if id != "" else {}


static func friends(c: CharacterData) -> Array:
	var out: Array = []
	for npc in c.npcs:
		if role_of(c, npc) in ["friend", "best_friend", "partner", "housemate"]:
			out.append(npc)
	return out


# ---------------------------------------------------------------- uygunluk

## NPC şu an okulda ya da işte mi? (hafta içi, ders/iş saatleri)
static func busy(c: CharacterData, npc: Dictionary, now_unix: float) -> String:
	var d: Dictionary = LifeClock.local_datetime(now_unix)
	var wd: int = int(d.get("weekday", 1))
	if wd == 0 or wd == 6:
		return ""
	var h: float = LifeClock.local_hour(now_unix)
	var age: float = age_of(c, npc)
	if age >= 6.0 and age < 18.0 and h >= 9.0 and h < 15.0:
		return "school"
	if age >= 18.0 and age < 65.0 and h >= 9.0 and h < 17.0 and absi(hash(str(npc["id"]))) % 2 == 0:
		return "work"
	return ""


static func romance_ok(c: CharacterData, npc: Dictionary) -> bool:
	var min_age: float = float(cfg().get("romance_min_age", 18))
	var age_npc: float = age_of(c, npc)
	return c.age_cache >= min_age and age_npc >= min_age \
		and absf(age_npc - c.age_cache) <= float(cfg().get("romance_max_age_gap", 12)) \
		and str(npc.get("role", "")) != "elder_neighbor"


## Bu etkileşim şu an mümkün mü? "" = evet; değilse neden (ekranda gösterilir).
static func blocked_reason(c: CharacterData, npc: Dictionary, kind: String) -> String:
	var icfg: Dictionary = cfg().get("interactions", {}).get(kind, {})
	if icfg.is_empty():
		return "unknown"
	if c.age_cache < 3.0:
		return "too_young"
	if bool(icfg.get("adult", false)) and not romance_ok(c, npc):
		return "not_adult"
	if icfg.has("mode") and c.mode != str(icfg["mode"]):
		return "mode"
	if icfg.has("needs_role") and not has_role(c, npc, str(icfg["needs_role"])):
		return "role"
	if kind != "apologize" and has_role(c, npc, "rival"):
		return "rival"
	match kind:
		"confess":
			if has_role(c, npc, "partner"):
				return "already"
			if not partner(c).is_empty():
				return "has_partner"
		"move_in":
			if not housemate(c).is_empty():
				return "has_housemate"
			if not (role_of(c, npc) in ["partner", "best_friend"]):
				return "not_close"
		"invite":
			if str(state(c).get("visitor", {}).get("id", "")) != "":
				return "has_visitor"
	return ""


# ---------------------------------------------------------------- etkileşim

## Karakter ile NPC arasındaki etkileşim. Önce NPC karar verir (meşgul, isteksiz, kabul).
## Dönüş: {result: "accepted"|"busy"|"declined"|"argument"|"blocked", line, npc}
static func interact(c: CharacterData, npc_id: String, kind: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var npc: Dictionary = find(c, npc_id)
	if npc.is_empty():
		return {"result": "blocked", "reason": "unknown"}
	var why: String = blocked_reason(c, npc, kind)
	if why != "":
		return {"result": "blocked", "reason": why, "npc": npc}
	var lines: Dictionary = cfg().get("lines", {})
	var b: String = busy(c, npc, now_unix)
	if b != "" and kind != "call":
		return {"result": "busy", "line": str(lines.get("busy", [""])[0 if b == "school" else 1]), "npc": npc}
	match kind:
		"confess":
			return _ask(c, npc, kind, now_unix, rng, "confess_yes", "confess_no")
		"move_in":
			return _ask(c, npc, kind, now_unix, rng, "move_yes", "move_no")
		"apologize":
			return _ask(c, npc, kind, now_unix, rng, "apology_yes", "apology_no")
	# Sıradan buluşmalar: NPC kendi bakışına ve ruh hâline göre kabul eder.
	var v: Dictionary = npc["view"]
	var p: float = 0.45 + 0.6 * float(v.get("affection", 0.0)) + 0.3 * float(npc.get("mood", 0.5)) \
		+ 0.15 * float(npc["personality"].get("extraversion", 0.0)) - 0.6 * float(v.get("annoyance", 0.0))
	if rng.randf() > clampf(p, 0.1, 0.95):
		return {"result": "declined", "line": _pick_line(lines.get("decline", []), rng), "npc": npc}
	# Ara sıra küçük bir tartışma çıkabilir (ikisinin de sabrına bağlı).
	var patience: float = (float(c.personality.get("patience", 0.0)) + float(npc["personality"].get("patience", 0.0))) / 2.0
	if rng.randf() < float(cfg().get("conflict_chance", 0.06)) * (1.0 - patience):
		_argument(c, npc, now_unix)
		return {"result": "argument", "line": _pick_line(lines.get("argument", []), rng), "npc": npc}
	_apply(c, npc, kind, now_unix)
	return {"result": "accepted", "line": _pick_line(lines.get("accept", []), rng), "npc": npc}


static func _ask(c: CharacterData, npc: Dictionary, kind: String, now_unix: float, rng: RandomNumberGenerator,
		yes_key: String, no_key: String) -> Dictionary:
	var lines: Dictionary = cfg().get("lines", {})
	var v: Dictionary = npc["view"]
	var score: float = 0.0
	match kind:
		"confess":
			score = float(v.get("affection", 0.0)) + float(v.get("romantic_attraction", 0.0)) - 0.9
		"move_in":
			score = float(v.get("affection", 0.0)) + float(v.get("closeness", 0.0)) + float(v.get("trust", 0.0)) - 1.45
		"apologize":
			score = 0.2 + 0.5 * float(npc["personality"].get("warmth", 0.0)) + 0.4 * float(v.get("affection", 0.0)) - float(v.get("resentment", 0.0))
	var p: float = 1.0 / (1.0 + exp(-score * 6.0))
	if rng.randf() >= p:
		Relationship.add({"dims": v}, "annoyance", 0.03 if kind != "apologize" else 0.0)
		MemorySystem.add(c, "social_" + kind + "_no", str(npc["id"]), -0.3, 0.6, now_unix)
		return {"result": "declined", "line": _pick_line(lines.get(no_key, []), rng), "npc": npc}
	match kind:
		"confess":
			set_role(c, npc, "partner", true)
			Relationship.add({"dims": v}, "romantic_attraction", 0.1)
			MemorySystem.add(c, "life_event", "became_partner", 0.85, 0.95, now_unix)
			Progress.bump(c, "partners")
		"move_in":
			set_role(c, npc, "housemate", true)
			state(c)["housemate"] = str(npc["id"])
			MemorySystem.add(c, "life_event", "moved_in", 0.85, 0.95, now_unix)
			Progress.bump(c, "moved_in")
		"apologize":
			set_role(c, npc, "rival", false)
			Relationship.set_dim(rel(c, npc), "resentment", 0.0)
			v["resentment"] = 0.0
			Relationship.add(rel(c, npc), "trust", 0.03)
			MemorySystem.add(c, "social", "makeup", 0.5, 0.6, now_unix)
	npc["last_contact"] = now_unix
	return {"result": "accepted", "line": _pick_line(lines.get(yes_key, []), rng), "npc": npc}


## Başarılı buluşmanın etkisi: ihtiyaçlar, iki tarafın bakışı, anı, sayaç.
static func _apply(c: CharacterData, npc: Dictionary, kind: String, now_unix: float) -> void:
	var icfg: Dictionary = cfg().get("interactions", {}).get(kind, {})
	NeedsSystem.apply_effects(c, icfg.get("effects", {}))
	EmotionSystem.impulse(c, "loneliness", -0.2)
	EmotionSystem.impulse(c, "happiness", 0.08)
	var mine: Dictionary = rel(c, npc)
	var theirs: Dictionary = {"dims": npc["view"]}
	var dd: Dictionary = icfg.get("dims", {})
	var warmth_c: float = 1.0 + 0.3 * float(c.personality.get("warmth", 0.0))
	var warmth_n: float = 1.0 + 0.3 * float(npc["personality"].get("warmth", 0.0))
	for dim in dd.keys():
		Relationship.add(mine, str(dim), float(dd[dim]) * warmth_c)
		Relationship.add(theirs, str(dim), float(dd[dim]) * warmth_n)
	Relationship.add(mine, "trust", 0.01)
	Relationship.add(theirs, "trust", 0.01)
	npc["last_contact"] = now_unix
	npc["mood"] = clampf(float(npc.get("mood", 0.5)) + 0.1, 0.0, 1.0)
	MemorySystem.add(c, "social", kind + ":" + str(npc["id"]), 0.45, 0.5, now_unix)
	Progress.bump(c, "social_" + kind)
	Progress.bump(c, "social_total")
	if kind == "invite":
		state(c)["visitor"] = {"id": str(npc["id"]), "until": now_unix + float(icfg.get("visit_sec", 3600.0))}


static func _argument(c: CharacterData, npc: Dictionary, now_unix: float) -> void:
	var mine: Dictionary = rel(c, npc)
	Relationship.add(mine, "resentment", 0.25)
	Relationship.add(mine, "affection", -0.05)
	Relationship.add({"dims": npc["view"]}, "resentment", 0.25)
	if Relationship.get_dim(mine, "resentment") >= 0.45:
		set_role(c, npc, "rival", true)
	EmotionSystem.impulse(c, "anger", 0.15)
	EmotionSystem.impulse(c, "sadness", 0.1)
	MemorySystem.add(c, "social", "argument:" + str(npc["id"]), -0.5, 0.6, now_unix)
	npc["last_contact"] = now_unix


static func _pick_line(lines: Array, rng: RandomNumberGenerator) -> String:
	return "" if lines.is_empty() else str(lines[rng.randi() % lines.size()])


# ---------------------------------------------------------------- karakterin kendi seçtiği buluşmalar

## Karakterin seçtiği sosyal etkinlik bittiğinde: en yakın uygun arkadaşla görüşür.
## NPC meşgulse ya da istemezse görüşme olmaz (karakter biraz üzülür).
static func on_character_activity(c: CharacterData, act_id: String, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var kind: String = {"call_friend": "call", "meet_friend": "meet", "together_dinner": "", "together_tv": ""}.get(act_id, "")
	if act_id == "together_dinner" or act_id == "together_tv":
		var hm: Dictionary = housemate(c)
		if not hm.is_empty():
			var bonus: Dictionary = cfg().get("together_bonus", {})
			NeedsSystem.apply_effects(c, bonus)
			Relationship.add(rel(c, hm), "closeness", 0.02)
			Relationship.add({"dims": hm["view"]}, "closeness", 0.02)
			hm["last_contact"] = now_unix
		return {}
	if kind == "":
		return {}
	var best: Dictionary = {}
	var best_score: float = -INF
	for npc in c.npcs:
		if has_role(c, npc, "rival"):
			continue
		var d: Dictionary = dims(c, npc)
		var s: float = float(d.get("affection", 0.0)) + float(d.get("closeness", 0.0)) + rng.randf() * 0.2
		if s > best_score:
			best_score = s
			best = npc
	if best.is_empty():
		return {}
	return interact(c, str(best["id"]), kind, now_unix, rng)


## Etkinlik şartı (activities.json → requires_social).
static func matches(c: CharacterData, req: Dictionary) -> bool:
	if req.has("housemate"):
		return not housemate(c).is_empty()
	if c.age_cache < 3.0:
		return false
	var min_role: String = str(req.get("min_role", "acquaintance"))
	for npc in c.npcs:
		var r: String = role_of(c, npc)
		if min_role == "friend" and r in ["friend", "best_friend", "partner", "housemate"]:
			return true
		if min_role == "acquaintance" and r != "rival":
			return true
	return false


# ---------------------------------------------------------------- zaman

## Günde bir: görüşülmeyen ilişkiler yavaşça soğur, NPC'ler mesaj atabilir, mahalle haberleri.
## Uygulama kapalıyken de çağrılır (geçen her gün için).
static func daily(c: CharacterData, now_unix: float, rng: RandomNumberGenerator) -> Array:
	var events: Array = []
	if c.npcs.is_empty():
		return events
	var st: Dictionary = state(c)
	var key: String = LifeClock.local_date_key(now_unix)
	if str(st.get("last_day", "")) == key:
		return events
	st["last_day"] = key
	var decay: float = float(cfg().get("contact_decay_per_day", 0.015))
	for npc in c.npcs:
		var days: float = (now_unix - float(npc.get("last_contact", now_unix))) / 86400.0
		if days > 3.0 and not has_role(c, npc, "housemate"):
			Relationship.add(rel(c, npc), "closeness", -decay)
			Relationship.add({"dims": npc["view"]}, "closeness", -decay)
			Relationship.add(rel(c, npc), "longing", decay * 0.5)
		# Kırgınlık zamanla azalır (ama barışmak için yine de bir adım gerekir).
		Relationship.add(rel(c, npc), "resentment", -0.02)
		Relationship.add({"dims": npc["view"]}, "resentment", -0.03)
		npc["mood"] = clampf(float(npc.get("mood", 0.5)) + rng.randf_range(-0.15, 0.15), 0.1, 1.0)
		# NPC kendiliğinden yazar: ona olan sevgisi ve dışa dönüklüğü kadar.
		var v: Dictionary = npc["view"]
		var p: float = float(cfg().get("npc_initiate_chance", 0.35)) * (0.3 + float(v.get("affection", 0.0))) \
			* (1.0 + 0.5 * float(npc["personality"].get("extraversion", 0.0)))
		if c.age_cache >= 3.0 and rng.randf() < p:
			var msgs: Array = cfg().get("npc_messages", [])
			if not msgs.is_empty():
				var text: String = str(msgs[rng.randi() % msgs.size()]).replace("{name}", str(npc["name"]))
				_push(st, "messages", {"t": now_unix, "from": str(npc["id"]), "text": text, "read": false})
				Relationship.add(rel(c, npc), "affection", 0.01)
				events.append({"event": "message", "npc": str(npc["id"])})
	# Mahalle haberleri: iki NPC arasındaki ilişki de kendi kendine gelişir.
	if c.npcs.size() >= 2 and rng.randf() < float(cfg().get("news_chance_per_day", 0.6)):
		var a: Dictionary = c.npcs[rng.randi() % c.npcs.size()]
		var b: Dictionary = c.npcs[rng.randi() % c.npcs.size()]
		if str(a["id"]) != str(b["id"]):
			var pa: Dictionary = a.get("pairs", {})
			var cur: float = float(pa.get(str(b["id"]), 0.0))
			var kind: String
			if cur < -0.2 and rng.randf() < 0.6:
				kind = "makeup"
				cur = 0.1
			elif rng.randf() < 0.25:
				kind = "argue"
				cur -= 0.4
			else:
				kind = "friends" if cur < 0.5 else "couple"
				cur += 0.25
			if kind == "couple" and (age_of(c, a) < 18.0 or age_of(c, b) < 18.0):
				kind = "friends"
			pa[str(b["id"])] = clampf(cur, -1.0, 1.0)
			a["pairs"] = pa
			var pb: Dictionary = b.get("pairs", {})
			pb[str(a["id"])] = clampf(cur, -1.0, 1.0)
			b["pairs"] = pb
			var text2: String = str(cfg().get("news", {}).get(kind, "")).replace("{a}", str(a["name"])).replace("{b}", str(b["name"]))
			_push(st, "news", {"t": now_unix, "kind": kind, "text": text2})
			events.append({"event": "news", "kind": kind})
	return events


static func _push(st: Dictionary, key: String, item: Dictionary) -> void:
	var list: Array = st.get(key, [])
	list.append(item)
	while list.size() > int(cfg().get("max_messages", 40)):
		list.remove_at(0)
	st[key] = list


## Misafir zamanı doldu mu? Ev arkadaşının evdeki etkinliği.
static func tick(c: CharacterData, dt: float, now_unix: float, rng: RandomNumberGenerator) -> void:
	var st: Dictionary = state(c)
	var vis: Dictionary = st.get("visitor", {})
	if not vis.is_empty() and now_unix >= float(vis.get("until", 0.0)):
		st["visitor"] = {}
	var hm: Dictionary = housemate(c)
	if hm.is_empty():
		return
	st["hm_left"] = float(st.get("hm_left", 0.0)) - dt
	if float(st["hm_left"]) > 0.0:
		return
	var acts: Array = cfg().get("housemate_activities", ["relax_sofa"])
	var h: float = LifeClock.local_hour(now_unix)
	var act: String = "sleep" if h >= 23.0 or h < 7.0 else str(acts[rng.randi() % acts.size()])
	if busy(c, hm, now_unix) == "work":
		act = "at_work"
	st["hm_activity"] = act
	st["hm_left"] = 600.0 * rng.randf_range(0.6, 1.6)


## Ev arkadaşının şu anki odası ("" = evde değil).
static func housemate_room(c: CharacterData) -> String:
	if housemate(c).is_empty():
		return ""
	var act: String = str(state(c).get("hm_activity", "relax_sofa"))
	if act == "at_work":
		return ""
	var r: String = RoomActivity.room_for(act)
	return r if r != "" else "living"


static func unread(c: CharacterData) -> int:
	var n: int = 0
	for m in state(c).get("messages", []):
		if not bool(m.get("read", false)):
			n += 1
	return n
