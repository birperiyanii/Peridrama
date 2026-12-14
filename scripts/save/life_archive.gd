class_name LifeArchive
extends RefCounted
## Yaşam Arşivi: sona eren hayatlar burada sonsuza dek saklanır (biyografi, albüm, günlük,
## rüyalar, can dostları, rozetler). Her hayat ayrı bir dosyadır; hiçbir dosya silinmez.
## Kayıt yuvası boşaltılırken eski kayıt da silinmez, ".retired_<zaman>" adıyla kenara alınır.

static var archive_dir: String = "user://archive"


static func path_for(id: String) -> String:
	return "%s/%s.json" % [archive_dir, id]


## Arşiv kaydını oluşturur (biyografi verilerle yazılır; uydurma yok).
static func build_entry(c: CharacterData, now_unix: float, choice: String) -> Dictionary:
	var ended: float = float(c.life_end.get("ended_at", now_unix))
	var age: float = c.age_years(ended)
	var album: Array = []
	var sorted: Array = c.memories.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return MemorySystem.salience(a, ended) > MemorySystem.salience(b, ended))
	for m in sorted:
		if album.size() >= 24:
			break
		album.append(m)
	var titles: Array = []
	for id in c.achievements.keys():
		titles.append(str(Achievements.get_def(str(id)).get("title", id)))
	var pets: Array = []
	for p in c.pets:
		pets.append({"name": str(p["name"]), "species": str(p["species"])})
	for p in c.pet_memorial:
		pets.append({"name": str(p["name"]), "species": str(p["species"]), "passed": true})
	return {
		"archive_version": 1,
		"id": c.id,
		"name": c.display_name,
		"mode": c.mode,
		"origin": str(c.mode_options.get("origin", "")),
		"born": c.birth_unix,
		"ended": ended,
		"age": age,
		"days_lived": maxf(0.0, ended - c.birth_unix) / 86400.0,
		"appearance": c.appearance,
		"choice": choice,
		"biography": biography(c, ended, choice),
		"album": album,
		"journal": c.journal.slice(maxi(0, c.journal.size() - 30)),
		"dreams": c.dreams.slice(maxi(0, c.dreams.size() - 12)),
		"achievements": titles,
		"pets": pets,
		"stats": c.stats.duplicate(),
		"skills": c.skills.duplicate(),
		"personality": c.personality.duplicate(),
	}


## Biyografi paragrafları: doğum, sevdikleri, can dostları, iz bıraktıkları, oyuncuyla bağı, son söz.
static func biography(c: CharacterData, ended: float, choice: String) -> Array:
	var out: Array = []
	var born: Dictionary = LifeClock.local_datetime(c.birth_unix)
	var age: int = int(c.age_years(ended))
	var origin: String = "dünyaya geldi"
	if c.mode == "dream_child" and str(c.mode_options.get("origin", "")) == "adopted":
		origin = "evlat edinilerek yeni evine geldi"
	elif c.mode == "timeless":
		origin = "hayatına %d yaşında başladı" % int(float(c.mode_options.get("start_age", 0.0)))
	out.append("%s, %02d.%02d.%d tarihinde %s ve %d yaşına kadar yaşadı." % [
		c.display_name, int(born["day"]), int(born["month"]), int(born["year"]), origin, age])
	var nouns: Dictionary = DreamWriter.cfg().get("reflection", {}).get("nouns", {})
	var ranked: Array = c.habits.keys()
	ranked.sort_custom(func(a: String, b: String) -> bool: return float(c.habits[a]) > float(c.habits[b]))
	var loves: Array = []
	for id in ranked:
		if nouns.has(id) and not RoomActivity.is_sleeping(str(id)):
			loves.append(str(nouns[id]))
		if loves.size() >= 2:
			break
	if loves.size() == 2:
		out.append("En çok %s ve %s severdi." % [loves[0], loves[1]])
	elif loves.size() == 1:
		out.append("En çok %s severdi." % loves[0])
	var friends: Array = []
	for p in c.pets:
		friends.append("%s (%s)" % [str(p["name"]), PetSim.species_label(str(p["species"])).to_lower()])
	for p in c.pet_memorial:
		friends.append("%s (%s)" % [str(p["name"]), PetSim.species_label(str(p["species"])).to_lower()])
	if not friends.is_empty():
		out.append("Can dostları: %s." % ", ".join(friends))
	out.append("Günlüğüne %d sayfa yazdı, %d rüya gördü, %d rozet kazandı." % [
		Progress.stat(c, "journal_pages"), int(c.stats.get("dreams", 0)), c.achievements.size()])
	var bond: Dictionary = c.bond()
	var warmth: float = float(bond.get("trust", 0.0)) + float(bond.get("affection", 0.0))
	if warmth >= 1.0:
		out.append("Seninle arasında çok güçlü bir bağ vardı.")
	elif warmth >= 0.5:
		out.append("Seninle güzel bir dostluğu vardı.")
	else:
		out.append("Kendi yolunu seçmeyi seven, bağımsız biriydi.")
	out.append(str(LifeEnd.cfg().get("grave_text" if choice == "grave" else "museum_text", "")))
	return out


static func save(entry: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(archive_dir)
	var path: String = path_for(str(entry.get("id", "life_%d" % int(Time.get_unix_time_from_system()))))
	if FileAccess.file_exists(path):
		# Aynı kimlikle ikinci kez yazılırsa eskisi korunur, yenisi ayrı adla saklanır.
		path = path.trim_suffix(".json") + "_%d.json" % int(Time.get_unix_time_from_system())
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Arşiv yazılamadı: %s" % tmp)
		return false
	f.store_string(JSON.stringify(entry))
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK


static func list() -> Array:
	var out: Array = []
	var dir := DirAccess.open(archive_dir)
	if dir == null:
		return out
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		var e: Dictionary = load_file(archive_dir + "/" + file)
		if not e.is_empty():
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("ended", 0.0)) > float(b.get("ended", 0.0)))
	return out


static func load_file(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


## Kayıt yuvasını yeni bir hayat için boşaltır. Eski dosyalar silinmez, kenara alınır.
static func retire_slot(slot: int, now_unix: float) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var p: String = SaveManager.slot_path(slot, suffix)
		if FileAccess.file_exists(p):
			DirAccess.rename_absolute(p, SaveManager.slot_path(slot, "%s.retired_%d" % [suffix, int(now_unix)]))
