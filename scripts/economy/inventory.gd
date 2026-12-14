class_name Inventory
extends RefCounted
## Envanter: eşya kimliği → adet. Kıyafetler gardıropta (c.wardrobe), dekorasyon yerleşimi c.decor'da.
## Hatıra eşyaları ("keepsake") satılamaz ve silinemez.


static func count(c: CharacterData, id: String) -> int:
	return int(c.inventory.get(id, 0))


static func add(c: CharacterData, id: String, n: int = 1) -> void:
	c.inventory[id] = count(c, id) + n


static func take(c: CharacterData, id: String, n: int = 1) -> bool:
	if count(c, id) < n:
		return false
	var left: int = count(c, id) - n
	if left <= 0:
		c.inventory.erase(id)
	else:
		c.inventory[id] = left
	return true


static func can_remove(id: String) -> bool:
	return not bool(ItemDB.get_def(id).get("keepsake", false))


## Karakterin yaşına uygun, elde bulunan yiyecekler (çoktan aza).
static func foods_for(c: CharacterData) -> Array:
	var out: Array = []
	for id in ItemDB.in_category("food"):
		if count(c, id) > 0 and ItemDB.age_ok(id, c.age_cache):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return count(c, a) > count(c, b))
	return out


static func owns_clothing(c: CharacterData, id: String) -> bool:
	return c.wardrobe.has(id)


## Odaya dekor koyar (ilk boş yuvaya). Dekor zaten bir yerdeyse önce oradan kalkar.
static func place_decor(c: CharacterData, id: String, room: String) -> String:
	if count(c, id) <= 0:
		return ""
	var place: String = str(ItemDB.get_def(id).get("place", "floor"))
	var slots: Dictionary = RoomActivity.room(room).get("decor_slots", {})
	remove_decor(c, id)
	var placed: Dictionary = c.decor.get(room, {})
	for slot in slots.keys():
		var kind: String = "wall" if str(slot) == "wall" else "floor"
		if kind == place and not placed.has(slot):
			placed[slot] = id
			c.decor[room] = placed
			Progress.bump(c, "decor_placed")
			Progress.collect(c, "decor", id)
			return str(slot)
	return ""


static func remove_decor(c: CharacterData, id: String) -> void:
	for room in c.decor.keys():
		var placed: Dictionary = c.decor[room]
		for slot in placed.keys():
			if str(placed[slot]) == id:
				placed.erase(slot)


static func decor_room(c: CharacterData, id: String) -> String:
	for room in c.decor.keys():
		for slot in c.decor[room].keys():
			if str(c.decor[room][slot]) == id:
				return str(room)
	return ""
