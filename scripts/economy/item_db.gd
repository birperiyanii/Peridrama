class_name ItemDB
extends RefCounted
## Eşya kataloğu (data/configurations/items.json): yiyecek, kıyafet, aksesuar, dekorasyon.

const PATH := "res://data/configurations/items.json"


static func all() -> Dictionary:
	return PConfig.load_json(PATH).get("items", {})


static func get_def(id: String) -> Dictionary:
	return all().get(id, {})


static func exists(id: String) -> bool:
	return all().has(id)


static func name_of(id: String) -> String:
	return str(get_def(id).get("name", id))


static func icon_of(id: String) -> String:
	return str(get_def(id).get("icon", ""))


static func category(id: String) -> String:
	return str(get_def(id).get("category", ""))


static func price(id: String) -> Dictionary:
	return get_def(id).get("price", {})


static func in_shop(shop_id: String) -> Array:
	var out: Array = []
	for id in all().keys():
		if str(all()[id].get("shop", "")) == shop_id:
			out.append(id)
	return out


static func in_category(cat: String) -> Array:
	var out: Array = []
	for id in all().keys():
		if str(all()[id].get("category", "")) == cat:
			out.append(id)
	return out


## Yaşa uygun mu (ör. biberon yalnızca bebek ve küçük çocuk için).
static func age_ok(id: String, age: float) -> bool:
	var d: Dictionary = get_def(id)
	if d.has("min_age") and age < float(d["min_age"]):
		return false
	if d.has("max_age") and age >= float(d["max_age"]):
		return false
	return true
