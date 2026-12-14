class_name Achievements
extends RefCounted
## Başarımlar (data/configurations/achievements.json). Her biri bir kez açılır, ödülü bir kez verilir.
## Kaçırılan görev yoktur; günlük giriş zorunlu değildir.

const PATH := "res://data/configurations/achievements.json"


static func cfg() -> Dictionary:
	return PConfig.load_json(PATH)


static func all() -> Array:
	return cfg().get("achievements", [])


static func categories() -> Array:
	return cfg().get("categories", [])


static func get_def(id: String) -> Dictionary:
	for a in all():
		if str(a["id"]) == id:
			return a
	return {}


static func is_unlocked(c: CharacterData, id: String) -> bool:
	return c.achievements.has(id)


## 0..1 ilerleme (rozet ekranındaki çubuk için).
static func progress_of(c: CharacterData, a: Dictionary) -> float:
	var need: float = maxf(1.0, float(a.get("gte", 1)))
	return clampf(float(Progress.stat(c, str(a.get("stat", "")))) / need, 0.0, 1.0)


## Yeni açılan başarımları işaretler ve listesini döndürür. Ödülü çağıran verir
## (GameState); böylece bu sınıf testlerde cüzdana dokunmadan denenebilir.
static func check(c: CharacterData, now_unix: float) -> Array:
	var out: Array = []
	for a in all():
		var id: String = str(a["id"])
		if c.achievements.has(id):
			continue
		if Progress.stat(c, str(a.get("stat", ""))) >= int(a.get("gte", 1)):
			c.achievements[id] = now_unix
			out.append(a)
	return out


static func unlocked_count(c: CharacterData) -> int:
	return c.achievements.size()
