class_name PSettings
extends RefCounted
## Oyuncu ayarları (user://settings.cfg). Yaşam kayıtlarından ayrı tutulur.
##
## Görünüm modu (karar 2026-12-14): görseller 2D, 2.5D ve 3D arasında değişebilir.
## "auto" cihaza göre seçer; oyuncu ayarlardan istediğine geçebilir. Simülasyon
## görünümden bağımsızdır, mod değişince karakterin hayatında hiçbir şey değişmez.

const PATH := "user://settings.cfg"
const VIEW_MODES: Array[String] = ["auto", "2d", "2.5d", "3d"]
const VIEW_LABELS: Dictionary = {"auto": "Otomatik", "2d": "2D", "2.5d": "2.5D", "3d": "3D"}

static var _cfg: ConfigFile = null


static func _file() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		if FileAccess.file_exists(PATH):
			var err: int = _cfg.load(PATH)
			if err != OK:
				push_warning("Ayar dosyası okunamadı (%d), varsayılanlar kullanılıyor." % err)
	return _cfg


static func get_setting(section: String, key: String, default_value: Variant) -> Variant:
	return _file().get_value(section, key, default_value)


static func set_setting(section: String, key: String, value: Variant) -> bool:
	_file().set_value(section, key, value)
	var err: int = _file().save(PATH)
	if err != OK:
		push_error("Ayar kaydedilemedi: %d" % err)
		return false
	return true


# ------------------------------------------------------------------ görünüm modu

static func view_mode_setting() -> String:
	var v: String = str(get_setting("graphics", "view_mode", "auto"))
	return v if VIEW_MODES.has(v) else "auto"


static func set_view_mode_setting(mode: String) -> bool:
	if not VIEW_MODES.has(mode):
		return false
	return set_setting("graphics", "view_mode", mode)


static func next_view_mode(mode: String) -> String:
	var i: int = VIEW_MODES.find(mode)
	return VIEW_MODES[(i + 1) % VIEW_MODES.size()]


static func view_label(mode: String) -> String:
	return str(VIEW_LABELS.get(mode, mode))


## Ayar "auto" ise cihaza göre gerçek modu döndürür.
static func resolved_view_mode() -> String:
	var s: String = view_mode_setting()
	if s != "auto":
		return s
	return auto_view_mode_for(OS.has_feature("mobile"), physical_memory_gb())


## Cihaz belleğine göre seçim. Eşikler data/configurations/graphics.json içindedir.
static func auto_view_mode_for(is_mobile: bool, memory_gb: float) -> String:
	var a: Dictionary = PConfig.graphics()["auto"]
	if not is_mobile:
		return str(a["desktop"])
	if memory_gb <= 0.0:
		return str(a["unknown"])
	if memory_gb < float(a["mobile_2d_below_gb"]):
		return "2d"
	if memory_gb < float(a["mobile_3d_from_gb"]):
		return "2.5d"
	return "3d"


## Fiziksel bellek (GB). Bilinmiyorsa -1. OS.get_memory_info Godot 4.3 ile geldi.
static func physical_memory_gb() -> float:
	if not OS.has_method("get_memory_info"):
		return -1.0
	var info: Variant = OS.call("get_memory_info")
	if not (info is Dictionary):
		return -1.0
	var bytes: float = float((info as Dictionary).get("physical", -1))
	if bytes <= 0.0:
		return -1.0
	return bytes / 1073741824.0
