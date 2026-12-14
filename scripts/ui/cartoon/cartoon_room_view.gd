class_name CartoonRoomView
extends RoomView
## 2D çizgi oda görünümü (Tom/Pou tarzı): gökyüzü + oda çizimi + gece karartması + büyük karakter.
## Oda görselleri 720x1280 tasarlandı; her ekran oranında "kaplayacak" şekilde ölçeklenir ve
## karakter halının üstüne, aynı ölçekle yerleştirilir.

const DESIGN := Vector2(720, 1280)
const FEET := Vector2(360, 1012)

var appearance: Dictionary = {}
var character: CartoonCharacter
var sky: SkyView
var _bg: TextureRect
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
	resized.connect(relayout)
	_apply_room()
	relayout.call_deferred()


func set_room(p_room: String) -> void:
	room_id = p_room
	if _bg != null:
		_apply_room()


func _apply_room() -> void:
	_bg.texture = UiStyle.tex(str(RoomActivity.room(room_id).get("bg", "")))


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
