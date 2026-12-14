class_name PConfig
extends RefCounted
## JSON yapılandırma dosyalarını yükler ve önbelleğe alır.
## Sabit değerler kodda değil data/configurations altında tutulur.

const SIMULATION_PATH := "res://data/configurations/simulation.json"
const ACTIVITIES_PATH := "res://data/configurations/activities.json"
const JOURNAL_PATH := "res://data/configurations/journal_templates.json"
const GRAPHICS_PATH := "res://data/configurations/graphics.json"

static var _cache: Dictionary = {}


static func load_json(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var data: Dictionary = {}
	if not FileAccess.file_exists(path):
		push_error("Yapılandırma dosyası bulunamadı: %s" % path)
		return data
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Yapılandırma dosyası açılamadı: %s" % path)
		return data
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("Yapılandırma dosyası geçerli bir JSON nesnesi değil: %s" % path)
	_cache[path] = data
	return data


static func simulation() -> Dictionary:
	return load_json(SIMULATION_PATH)


static func activities() -> Dictionary:
	return load_json(ACTIVITIES_PATH)


static func journal() -> Dictionary:
	return load_json(JOURNAL_PATH)


static func graphics() -> Dictionary:
	return load_json(GRAPHICS_PATH)
