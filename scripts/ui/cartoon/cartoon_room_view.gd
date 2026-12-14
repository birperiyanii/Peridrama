class_name CartoonRoomView
extends RoomView
## 2D çizgi oda görünümü (Tom/Pou tarzı): gökyüzü + oda çizimi + gece karartması + büyük karakter.
## Oda görselleri 720x1280 tasarlandı; her ekran oranında "kaplayacak" şekilde ölçeklenir ve
## karakter halının üstüne, aynı ölçekle yerleştirilir.

const DESIGN := Vector2(720, 1280)
const FEET := Vector2(360, 1012)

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
