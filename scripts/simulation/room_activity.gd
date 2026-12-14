class_name RoomActivity
extends RefCounted
## Aktivitelerin hangi odada yapıldığı ve odaların eylemleri (data/configurations/rooms.json).
## Simülasyon odadan habersizdir; bu sınıf yalnızca veriyi okur.

const ROOMS_PATH := "res://data/configurations/rooms.json"


static func rooms() -> Array:
	return PConfig.load_json(ROOMS_PATH).get("rooms", [])


static func room_ids() -> Array:
	var out: Array = []
	for r in rooms():
		out.append(str(r["id"]))
	return out


static func room(id: String) -> Dictionary:
	for r in rooms():
		if str(r["id"]) == id:
			return r
	return {}


## Aktivitenin odası; boşsa karakter oyuncunun bulunduğu odaya gelir.
static func room_for(activity: String) -> String:
	return str(ActivityDB.get_def(activity).get("room", ""))


static func prop_for(activity: String) -> String:
	return str(ActivityDB.get_def(activity).get("prop", ""))


static func want_text(activity: String) -> String:
	return str(ActivityDB.get_def(activity).get("want", ""))


static func is_sleeping(activity: String) -> bool:
	return activity == "sleep" or activity == "nap"


static func is_eating(activity: String) -> bool:
	return activity == "eat_meal" or activity == "eat_snack"
