class_name Reflection
extends RefCounted
## Öz değerlendirme ve kişilik değişimi.
##
## Kişilik zamanla değişir: her gün, o gün en çok yapılan etkinliklerin kişilik yakınlıkları
## (activities.json → affinity) yönünde çok küçük bir kayma olur (günde en fazla max_per_day).
## Böylece örneğin çok kitap okuyan karakter biraz daha meraklı, çok sosyal olan biraz daha dışa
## dönük olur. Değişim yavaştır ve geri dönebilir.
##
## Öz değerlendirme: belirli aralıklarla karakter günlüğüne geçmiş kararları ve davranışları
## üzerine kısa bir sayfa yazar. Yalnızca gerçekten olan veriye dayanır.


static func cfg() -> Dictionary:
	return DreamWriter.cfg()


## Günlük kişilik kayması. Son çağrıdan bu yana yapılan etkinlik sayılarına göre.
static func drift(c: CharacterData) -> Dictionary:
	var plog: Dictionary = c.personality_log
	var prev: Dictionary = plog.get("habits_at", {})
	var dcfg: Dictionary = cfg().get("drift", {})
	var per: float = float(dcfg.get("per_activity", 0.003))
	var cap: float = float(dcfg.get("max_per_day", 0.03))
	var change: Dictionary = {}
	for id in c.habits.keys():
		var n: float = float(c.habits[id]) - float(prev.get(id, 0.0))
		if n <= 0.0:
			continue
		var aff: Dictionary = ActivityDB.get_def(str(id)).get("affinity", {})
		for axis in aff.keys():
			change[axis] = float(change.get(axis, 0.0)) + per * n * float(aff[axis])
	for axis in change.keys():
		var delta: float = clampf(float(change[axis]), -cap, cap)
		change[axis] = delta
		if c.personality.has(axis):
			c.personality[axis] = clampf(float(c.personality[axis]) + delta, -1.0, 1.0)
	plog["habits_at"] = c.habits.duplicate()
	c.personality_log = plog
	return change


## Zamanı geldiyse öz değerlendirme sayfası üretir (boş sözlük: henüz değil ya da söylenecek yok).
static func maybe_reflect(c: CharacterData, now_unix: float, rng: RandomNumberGenerator) -> Dictionary:
	var plog: Dictionary = c.personality_log
	if not plog.has("snapshot"):
		plog["snapshot"] = c.personality.duplicate()
		plog["last_reflect"] = now_unix
		plog["habits_snap"] = c.habits.duplicate()
		c.personality_log = plog
		return {}
	var every: float = float(cfg().get("reflection", {}).get("every_sec", 172800.0))
	if now_unix - float(plog.get("last_reflect", now_unix)) < every:
		return {}
	var lines: Array = compose(c, float(plog.get("last_reflect", now_unix)), now_unix)
	plog["snapshot"] = c.personality.duplicate()
	plog["last_reflect"] = now_unix
	plog["habits_snap"] = c.habits.duplicate()
	c.personality_log = plog
	if lines.size() < 2:
		return {}
	Progress.bump(c, "reflections")
	return {
		"id": "j%d" % (c.journal.size() + 1), "t": now_unix,
		"date": LifeClock.local_date_key(now_unix), "kind": "reflection",
		"text": " ".join(lines), "tpl": [],
	}


## Sayfanın cümleleri (yalnızca veriye dayanır).
static func compose(c: CharacterData, from_unix: float, now_unix: float) -> Array:
	var r: Dictionary = cfg().get("reflection", {})
	var plog: Dictionary = c.personality_log
	var lines: Array = []
	# 1) kişilikte fark edilen en büyük değişim
	var snap: Dictionary = plog.get("snapshot", {})
	var best_axis: String = ""
	var best_delta: float = 0.0
	for axis in c.personality.keys():
		var dlt: float = float(c.personality[axis]) - float(snap.get(axis, c.personality[axis]))
		if absf(dlt) > absf(best_delta):
			best_delta = dlt
			best_axis = str(axis)
	if absf(best_delta) >= 0.03:
		var table: Dictionary = r.get("axis_up", {}) if best_delta > 0.0 else r.get("axis_down", {})
		if table.has(best_axis):
			lines.append(str(table[best_axis]))
	# 2) en çok yapılan etkinlik
	var prev: Dictionary = plog.get("habits_snap", {})
	var fav: String = ""
	var fav_n: float = 0.0
	for id in c.habits.keys():
		var n: float = float(c.habits[id]) - float(prev.get(id, 0.0))
		if n > fav_n and r.get("nouns", {}).has(id):
			fav_n = n
			fav = str(id)
	if fav != "" and fav_n >= 2.0:
		lines.append(str(r.get("favorite", "")).replace("{noun}", str(r["nouns"][fav])))
	# 3) önerilere verdiği cevaplar
	var acc: int = MemorySystem.in_window(c, from_unix, now_unix, "player_accepted").size()
	var ref: int = MemorySystem.in_window(c, from_unix, now_unix, "player_refused").size()
	if ref >= 3 and ref > acc:
		lines.append(str(r.get("refused_many", "")))
	elif acc >= 4 and acc >= ref * 2:
		lines.append(str(r.get("accepted_many", "")))
	# 4) hastalık
	for h in HealthSystem.state(c).get("history", []):
		if float(h.get("ended", 0.0)) >= from_unix and float(h.get("ended", 0.0)) > 0.0:
			lines.append(str(r.get("was_sick", "")))
			break
	# 5) geleceğe bakış (yaşam evresine göre)
	var stage: String = LifeClock.stage_for_age(c.age_cache)
	var fut: String = str(r.get("future", {}).get(stage, ""))
	if fut != "":
		lines.append(fut)
	return lines
