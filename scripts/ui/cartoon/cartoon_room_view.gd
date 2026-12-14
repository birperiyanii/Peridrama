class_name CartoonRoomView
extends RoomView
## 2D çizgi oda görünümü (Tom/Pou tarzı): gökyüzü + oda çizimi + gece karartması + büyük karakter.
## Oda görselleri 720x1280 tasarlandı; her ekran oranında "kaplayacak" şekilde ölçeklenir ve
## karakter halının üstüne, aynı ölçekle yerleştirilir.

const DESIGN := Vector2(720, 1280)
const FEET := Vector2(360, 1012)
## Evcil hayvanların yer noktaları (tasarım koordinatı, ayak/taban ortası).
const PET_SLOTS: Array[Vector2] = [Vector2(128, 1080), Vector2(572, 1088)]
const STRAY_SLOT := Vector2(610, 1070)
## Misafir ya da ev arkadaşı varken hayvanlar sola toplanır.
const PET_SLOTS_SHARED: Array[Vector2] = [Vector2(110, 1086), Vector2(250, 1118)]
const COMPANION_FEET := Vector2(578, 1006)

signal companion_tapped(npc_id: String)

signal pet_tapped(pet_id: String)
signal pet_item_dropped(pet_id: String, item: String)

var appearance: Dictionary = {}
var decor: Dictionary = {}          # yuva → eşya (bu oda)
var weather: String = "sunny"
var character: CartoonCharacter
var sky: SkyView
var _bg: TextureRect
var _decor_layer: Control
var _outdoor_fx: WeatherFx
var _night: ColorRect
var _present: bool = true
var _s: float = 1.0
var _home_pos: Vector2 = Vector2.ZERO
var _pets_layer: Control
var _pet_views: Dictionary = {}     # pet id → PetView
var _stray_view: PetView = null
var _stray_species: String = ""
var companion: CartoonCharacter = null
var companion_id: String = ""


func view_mode() -> String:
	return "2d"


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky = SkyView.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	_decor_layer = Control.new()
	_decor_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_decor_layer)
	_night = ColorRect.new()
	_night.color = Color(0.04, 0.06, 0.2, 0.0)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_night)
	_pets_layer = Control.new()
	_pets_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pets_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pets_layer)
	character = CartoonCharacter.new()
	character.skin_color = skin_color
	character.hair_color = hair_color
	add_child(character)
	if not appearance.is_empty():
		character.setup(appearance)
	_outdoor_fx = WeatherFx.new()
	_outdoor_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_outdoor_fx)
	set_weather(weather)
	resized.connect(relayout)
	_apply_room()
	relayout.call_deferred()


func set_room(p_room: String) -> void:
	room_id = p_room
	if _bg != null:
		_apply_room()


func _apply_room() -> void:
	_bg.texture = UiStyle.tex(str(RoomActivity.room(room_id).get("bg", "")))
	_build_decor()


func set_rainbow(on: bool) -> void:
	if sky != null:
		sky.rainbow = on


func set_weather(kind: String) -> void:
	weather = kind
	if sky != null:
		sky.weather = kind
	if _outdoor_fx != null:
		_outdoor_fx.kind = kind if room_id == "garden" else "sunny"


## Odaya yerleştirilmiş dekor eşyaları (oyuncunun satın aldıkları).
func set_decor(p_decor: Dictionary) -> void:
	if p_decor.hash() == decor.hash():
		return
	decor = p_decor.duplicate()
	_build_decor()


func _build_decor() -> void:
	if _decor_layer == null:
		return
	for ch in _decor_layer.get_children():
		ch.queue_free()
	var slots: Dictionary = RoomActivity.room(room_id).get("decor_slots", {})
	for slot in decor.keys():
		if not slots.has(slot):
			continue
		var tr := TextureRect.new()
		tr.texture = UiStyle.tex(ItemDB.icon_of(str(decor[slot])))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_meta("slot", str(slot))
		tr.set_meta("pos", slots[slot])
		_decor_layer.add_child(tr)
	_layout_decor()


func _layout_decor() -> void:
	if _decor_layer == null:
		return
	var origin := Vector2((size.x - DESIGN.x * _s) / 2.0, (size.y - DESIGN.y * _s) / 2.0)
	for tr in _decor_layer.get_children():
		var p: Array = tr.get_meta("pos")
		var d: float = 140.0 * _s
		var anchor: Vector2 = origin + Vector2(float(p[0]), float(p[1])) * _s
		tr.size = Vector2(d, d)
		if str(tr.get_meta("slot")) == "wall":
			tr.position = anchor - Vector2(d, d) / 2.0
		else:
			tr.position = anchor - Vector2(d / 2.0, d)


func set_stage(p_stage: String) -> void:
	if character != null and character.stage != p_stage:
		character.set_stage(p_stage)
		relayout()


## Karakterin ekrandaki dikdörtgeni (balon yerleşimi için).
func character_rect() -> Rect2:
	if character == null:
		return Rect2()
	var s: Vector2 = character.scale
	var top_left: Vector2 = character.position + character.pivot_offset * (Vector2.ONE - s)
	return Rect2(top_left, character.size * s)


func relayout() -> void:
	if character == null:
		return
	_s = maxf(size.x / DESIGN.x, size.y / DESIGN.y)
	var origin := Vector2((size.x - DESIGN.x * _s) / 2.0, (size.y - DESIGN.y * _s) / 2.0)
	var feet: Vector2 = origin + FEET * _s
	var cs: float = _s * character.stage_scale()
	character.scale = Vector2(cs, cs)
	_home_pos = feet - character.pivot_offset
	if _present:
		character.position = _home_pos
	_layout_decor()
	_layout_pets()
	_layout_companion()


func set_character_present(present: bool, animate: bool = true) -> void:
	if character == null or present == _present:
		return
	_present = present
	var off := _home_pos + Vector2(size.x * 0.75, 0)
	if not animate:
		character.visible = present
		character.position = _home_pos
		character.modulate.a = 1.0
		return
	var tw := character.create_tween().set_parallel(true)
	if present:
		character.visible = true
		character.position = _home_pos - Vector2(size.x * 0.75, 0)
		character.modulate.a = 0.0
		tw.tween_property(character, "position", _home_pos, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(character, "modulate:a", 1.0, 0.2)
		tw.chain().tween_callback(func() -> void: character.react("arrive"))
	else:
		tw.tween_property(character, "position", off, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(character, "modulate:a", 0.0, 0.4)
		tw.chain().tween_callback(func() -> void: character.visible = false)


func is_character_present() -> bool:
	return _present


func set_state(p_activity: String, p_emotion: String, p_hour: float) -> void:
	super.set_state(p_activity, p_emotion, p_hour)
	if character == null:
		return
	character.set_state("" if activity_id == "idle" else activity_id, emotion)
	sky.hour = hour
	var a: float = 0.42 * RoomView.night_amount(hour)
	if room_id == "bedroom" and _present and RoomActivity.is_sleeping(activity_id):
		a = maxf(a, 0.55)
	_night.color.a = a


# ------------------------------------------------------------------ evcil hayvanlar

## Bu odadaki hayvanlar (canlı sözlükler; görünüm onları her karede okur) ve bahçedeki sokak hayvanı.
func set_pets(list: Array, stray_species: String = "") -> void:
	if _pets_layer == null:
		return
	var wanted: Dictionary = {}
	for p in list:
		wanted[str(p["id"])] = p
	for id in _pet_views.keys():
		if not wanted.has(id):
			(_pet_views[id] as PetView).queue_free()
			_pet_views.erase(id)
	var changed: bool = false
	for id in wanted.keys():
		if not _pet_views.has(id):
			var pv := PetView.new(wanted[id])
			pv.tapped.connect(func(pid: String) -> void: pet_tapped.emit(pid))
			pv.item_dropped.connect(func(pid: String, item: String) -> void: pet_item_dropped.emit(pid, item))
			_pets_layer.add_child(pv)
			_pet_views[id] = pv
			changed = true
		else:
			(_pet_views[id] as PetView).pet = wanted[id]
	if stray_species != _stray_species:
		_stray_species = stray_species
		if _stray_view != null:
			_stray_view.queue_free()
			_stray_view = null
		if stray_species != "":
			_stray_view = PetView.new({"id": "stray", "species": stray_species, "activity": "idle",
				"needs": {"hunger": 40.0, "energy": 70.0, "hygiene": 40.0, "fun": 50.0, "affection": 30.0}})
			_stray_view.tapped.connect(func(pid: String) -> void: pet_tapped.emit(pid))
			_stray_view.item_dropped.connect(func(pid: String, item: String) -> void: pet_item_dropped.emit(pid, item))
			_pets_layer.add_child(_stray_view)
		changed = true
	if changed:
		_layout_pets.call_deferred()


## Misafir ya da ev arkadaşı (NPC). Boş kimlik kaldırır.
func set_companion(npc_id: String, appearance: Dictionary = {}, p_stage: String = "adult", p_activity: String = "") -> void:
	if npc_id != companion_id:
		companion_id = npc_id
		if companion != null:
			companion.queue_free()
			companion = null
		if npc_id != "":
			companion = CartoonCharacter.new()
			add_child(companion)
			move_child(companion, _pets_layer.get_index() + 1)
			companion.setup(appearance)
			companion.set_stage(p_stage)
			companion.tapped.connect(func() -> void: companion_tapped.emit(companion_id))
		_layout_companion()
		_layout_pets()
	if companion != null:
		if companion.stage != p_stage:
			companion.set_stage(p_stage)
			_layout_companion()
		companion.set_state("" if p_activity == "idle" else p_activity, "happiness")


func _layout_companion() -> void:
	if companion == null:
		return
	var origin := Vector2((size.x - DESIGN.x * _s) / 2.0, (size.y - DESIGN.y * _s) / 2.0)
	var cs: float = _s * companion.stage_scale() * 0.9
	companion.scale = Vector2(cs, cs)
	companion.position = origin + COMPANION_FEET * _s - companion.pivot_offset


func pet_view(pet_id: String) -> PetView:
	if pet_id == "stray":
		return _stray_view
	return _pet_views.get(pet_id, null)


## Hayvanın ekrandaki dikdörtgeni (konuşma balonu için).
func pet_rect(pet_id: String) -> Rect2:
	if pet_id == "companion":
		if companion == null:
			return Rect2()
		var cs: Vector2 = companion.scale
		return Rect2(companion.position + companion.pivot_offset * (Vector2.ONE - cs), companion.size * cs)
	var pv: PetView = pet_view(pet_id)
	if pv == null:
		return Rect2()
	var sc: Vector2 = pv.scale
	return Rect2(pv.position + pv.pivot_offset * (Vector2.ONE - sc), pv.size * sc)


func _layout_pets() -> void:
	if _pets_layer == null:
		return
	var origin := Vector2((size.x - DESIGN.x * _s) / 2.0, (size.y - DESIGN.y * _s) / 2.0)
	var i: int = 0
	var now: float = Time.get_unix_time_from_system()
	for id in _pet_views.keys():
		var pv: PetView = _pet_views[id]
		var slots: Array[Vector2] = PET_SLOTS_SHARED if companion_id != "" else PET_SLOTS
		var slot: Vector2 = slots[mini(i, slots.size() - 1)]
		i += 1
		var k: float = (0.78 if pv.habitat() != "floor" else 0.62) * float(PetSim.stage(pv.pet, now).get("scale", 1.0))
		_place_pet(pv, origin + slot * _s, _s * k)
	if _stray_view != null:
		_place_pet(_stray_view, origin + STRAY_SLOT * _s, _s * 0.5)


func _place_pet(pv: PetView, anchor: Vector2, k: float) -> void:
	if not pv.is_node_ready():
		await pv.ready
	pv.scale = Vector2(k, k)
	pv.position = anchor - pv.pivot_offset
