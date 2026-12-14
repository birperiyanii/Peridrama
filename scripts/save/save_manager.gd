class_name SaveManager
extends RefCounted
## Güvenli kayıt: önce geçici dosyaya yaz, doğrula, sonra asıl dosyayla değiştir.
## Doğrulanan eski kayıt .bak olarak saklanır (yalnızca bir önceki yedek tutulur).
## Okunamayan bir ana kayıt silinmez, .corrupt_<zaman> adıyla kenara alınır.
## Yükleme sırası: .tmp (doğrulanırsa) -> ana -> .bak.
## Kayıt dosyası: {version, saved_at, checksum, payload(JSON metni)}.

const MAX_SLOTS := 3

static var save_dir: String = "user://saves"


static func slot_path(slot: int, suffix: String = "") -> String:
	return "%s/slot_%d.json%s" % [save_dir, slot, suffix]


static func slot_exists(slot: int) -> bool:
	return (
		FileAccess.file_exists(slot_path(slot))
		or FileAccess.file_exists(slot_path(slot, ".bak"))
		or FileAccess.file_exists(slot_path(slot, ".tmp"))
	)


static func save(slot: int, c: CharacterData, now_unix: float) -> bool:
	DirAccess.make_dir_recursive_absolute(save_dir)
	c.last_saved_unix = now_unix
	var payload_json: String = JSON.stringify(c.to_dict())
	var envelope: Dictionary = {
		"version": CharacterData.DATA_VERSION,
		"saved_at": now_unix,
		"checksum": payload_json.sha256_text(),
		"payload": payload_json,
	}
	var tmp_path: String = slot_path(slot, ".tmp")
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("Kayıt dosyası yazılamadı: %s" % tmp_path)
		return false
	file.store_string(JSON.stringify(envelope))
	file.close()
	if read_envelope(tmp_path).is_empty():
		push_error("Kayıt doğrulaması başarısız, ana kayıt korunuyor.")
		return false
	var main_path: String = slot_path(slot)
	if FileAccess.file_exists(main_path):
		if not read_envelope(main_path).is_empty():
			# Geçerli ana kayıt yedek olur (önceki yedeğin yerini alır).
			var bak_path: String = slot_path(slot, ".bak")
			if FileAccess.file_exists(bak_path):
				DirAccess.remove_absolute(bak_path)
			DirAccess.rename_absolute(main_path, bak_path)
		else:
			# Okunamayan ana kayıt silinmez; incelenebilmesi için kenara alınır.
			DirAccess.rename_absolute(main_path, slot_path(slot, ".corrupt_%d" % int(now_unix)))
	var err: int = DirAccess.rename_absolute(tmp_path, main_path)
	if err != OK:
		push_error("Kayıt yer değiştirme hatası: %d (geçici dosya duruyor, yükleme onu kullanır)" % err)
		return false
	return true


static func load_slot(slot: int) -> CharacterData:
	for suffix in [".tmp", "", ".bak"]:
		var env: Dictionary = read_envelope(slot_path(slot, suffix))
		if env.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(str(env["payload"]))
		if not (parsed is Dictionary):
			continue
		var data: Dictionary = _migrate(parsed, int(env["version"]))
		if data.is_empty():
			continue
		return CharacterData.from_dict(data)
	return null


## Dosyayı okur ve sağlama toplamını doğrular. Geçersizse boş sözlük döndürür.
static func read_envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var env: Dictionary = parsed
	for key in ["version", "checksum", "payload"]:
		if not env.has(key):
			return {}
	if str(env["payload"]).sha256_text() != str(env["checksum"]):
		return {}
	return env


static func slot_info(slot: int) -> Dictionary:
	var c: CharacterData = load_slot(slot)
	if c == null:
		return {"exists": slot_exists(slot), "valid": false}
	var now: float = Time.get_unix_time_from_system()
	return {
		"exists": true,
		"valid": true,
		"name": c.display_name,
		"stage": LifeClock.stage_label(c.stage(now)),
		"saved_at": c.last_saved_unix,
	}


## Sürüm geçişi. Şimdilik yalnızca sürüm 1 var; daha yeni sürümler yüklenmez.
static func _migrate(data: Dictionary, version: int) -> Dictionary:
	if version > CharacterData.DATA_VERSION:
		push_error("Kayıt daha yeni bir sürümden (v%d); bu sürüm yükleyemez." % version)
		return {}
	return data
