class_name CartoonCharacter
extends Control
## Parçalardan oluşan 2D çizgi karakter (Tom/Pou tarzı).
## Katmanlar: gövde, ten (renklenir), saç (renklenir), allık, gözler, ağız, eşya.
## Animasyonlar: nefes, göz kırpma, çiğneme, zıplama, baş sallama, kalpler, köpükler.
## Simülasyonu yalnızca okur; dokunma ve sürükle-bırakları sinyalle bildirir.

signal tapped
signal item_dropped(item: String, activity: String)
signal item_hover(item: String)

const BASE_SIZE := Vector2(400, 520)
const PART_DIR := "res://assets/characters/"
const STAGE_SCALE: Dictionary = {
	"infancy": 0.72, "childhood": 0.84, "teen": 0.94, "adult": 1.0, "elder": 0.97,
}

var skin_color: Color = Color("f6d5b8")
var hair_color: Color = Color("4a3123")
var hair_style: String = "short"
var shirt_color: Color = Color("ff8a65")
var pattern_path: String = ""
var accessory_path: String = ""
var activity: String = ""
var emotion: String = "calm"
var stage: String = "adult"
var prop_override: String = ""
var sick_look: String = ""            # HealthSystem.look(): "cold", "fever", "tooth", "plaster"...
const SICK_LAYERS: Dictionary = {
	"cold": "sick_cold.svg", "fever": "sick_fever.svg", "tooth": "sick_tooth.svg",
	"plaster": "sick_plaster.svg", "back": "sick_back.svg", "cough": "sick_cough.svg",
	"blue": "sick_blue.svg",
}
var interactive: bool = true

var _rig: Control
var _skin: TextureRect
var _hair: TextureRect
var _hair_back: TextureRect
var _legs: TextureRect
var _shirt: TextureRect
var _pattern: TextureRect
var _cardigan: TextureRect
var _wrinkles: TextureRect
var _accessory: TextureRect
var _sick: TextureRect
var _eyes: TextureRect
var _mouth: TextureRect
var _prop: TextureRect
var _zzz: Label
var _fx: Control
var _t: float = 0.0
var _blink_at: float = 2.0
var _blink_until: float = 0.0
var _react_until: float = 0.0
var _react_eyes: String = ""
var _react_mouth: String = ""
var _press_pos: Vector2 = Vector2.ZERO
var _press_time: float = -1.0
var _hover_count: int = 0


func _ready() -> void:
	custom_minimum_size = BASE_SIZE
	size = BASE_SIZE
	pivot_offset = Vector2(BASE_SIZE.x / 2.0, BASE_SIZE.y)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_rig = Control.new()
	_rig.size = BASE_SIZE
	_rig.pivot_offset = Vector2(BASE_SIZE.x / 2.0, BASE_SIZE.y)
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rig)
	_hair_back = _layer("hair_long_back.svg")
	_legs = _layer("char_legs.svg")
	_shirt = _layer("char_shirt.svg")
	_pattern = _layer("pattern_heart.svg")
	_cardigan = _layer("char_cardigan.svg")
	_skin = _layer("char_skin.svg")
	_wrinkles = _layer("wrinkles.svg")
	_hair = _layer("hair_short.svg")
	_layer("blush.svg")
	_eyes = _layer("eyes_open.svg")
	_mouth = _layer("mouth_smile.svg")
	_sick = _layer("sick_cold.svg")
	_sick.visible = false
	_accessory = _layer("acc_glasses.svg")
	_prop = TextureRect.new()
	_prop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prop.size = Vector2(150, 150)
	_prop.pivot_offset = Vector2(75, 75)
	_prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(_prop)
	_zzz = UiStyle.label("Z z z", 52, UiStyle.WHITE)
	_zzz.add_theme_color_override("font_outline_color", UiStyle.INK)
	_zzz.add_theme_constant_override("outline_size", 12)
	_zzz.position = Vector2(270, 20)
	_zzz.visible = false
	_rig.add_child(_zzz)
	_fx = Control.new()
	_fx.size = BASE_SIZE
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	apply_colors()
	_refresh()


func _layer(file: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = UiStyle.tex(PART_DIR + file)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = BASE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(tr)
	return tr


## Görünüş: ten/saç rengi, saç modeli, tişört, desen, aksesuar (gardırop).
func setup(appearance: Dictionary) -> void:
	skin_color = Color(str(appearance.get("skin_color", "#f6d5b8")))
	hair_color = Color(str(appearance.get("hair_color", "#4a3123")))
	hair_style = str(appearance.get("hair_style", "short"))
	var shirt_id: String = str(appearance.get("shirt", "shirt_coral"))
	shirt_color = Color(str(ItemDB.get_def(shirt_id).get("color", "#ff8a65")))
	pattern_path = str(ItemDB.get_def(str(appearance.get("pattern", ""))).get("overlay", ""))
	accessory_path = str(ItemDB.get_def(str(appearance.get("accessory", ""))).get("overlay", ""))
	apply_colors()


## Yaşa göre görünüş de değişir: bebekte tulum ve perçem, yaşlılıkta hırka, kırışıklık, beyaz saç.
func apply_colors() -> void:
	if _skin == null:
		return
	var baby: bool = stage == "infancy"
	var elder: bool = stage == "elder"
	_skin.modulate = skin_color
	var hair: Color = hair_color
	if elder:
		hair = hair_color.lerp(Color("d9d4cf"), 0.75)
	var style: String = "baby" if baby else hair_style
	_hair.texture = UiStyle.tex(PART_DIR + "hair_%s.svg" % style)
	_hair.modulate = hair
	_hair_back.visible = style == "long"
	_hair_back.modulate = hair
	_legs.visible = not baby
	_shirt.texture = UiStyle.tex(PART_DIR + ("char_onesie.svg" if baby else "char_shirt.svg"))
	_shirt.modulate = shirt_color
	_pattern.visible = pattern_path != "" and not baby
	if _pattern.visible:
		_pattern.texture = UiStyle.tex(pattern_path)
	_cardigan.visible = elder
	_wrinkles.visible = elder
	_accessory.visible = accessory_path != ""
	if _accessory.visible:
		_accessory.texture = UiStyle.tex(accessory_path)


func set_sick(look: String) -> void:
	if look != sick_look:
		sick_look = look
		_refresh()


func stage_scale() -> float:
	return float(STAGE_SCALE.get(stage, 1.0))


func set_stage(p_stage: String) -> void:
	if p_stage == stage:
		return
	stage = p_stage
	apply_colors()


func set_state(p_activity: String, p_emotion: String) -> void:
	if p_activity != activity:
		prop_override = ""
	activity = p_activity
	emotion = p_emotion
	_refresh()


# ------------------------------------------------------------------ ifadeler

func _face() -> Array:
	if _t < _react_until:
		return [_react_eyes, _react_mouth]
	if RoomActivity.is_sleeping(activity):
		return ["eyes_closed", "mouth_flat"]
	if RoomActivity.is_eating(activity):
		return ["eyes_happy", "mouth_o" if int(_t * 4.0) % 2 == 0 else "mouth_flat"]
	if sick_look != "":
		return ["eyes_sad", "mouth_frown" if sick_look == "blue" or sick_look == "tooth" else "mouth_flat"]
	match emotion:
		"excitement":
			return ["eyes_happy", "mouth_laugh"]
		"happiness", "calm":
			return ["eyes_open", "mouth_smile"]
		"sadness", "loneliness":
			return ["eyes_sad", "mouth_frown"]
		"anger":
			return ["eyes_angry", "mouth_flat"]
		"anxiety":
			return ["eyes_sad", "mouth_o"]
		_:
			return ["eyes_open", "mouth_flat"]


func _refresh() -> void:
	if _eyes == null:
		return
	var face: Array = _face()
	var eyes: String = str(face[0])
	if eyes == "eyes_open" and _t < _blink_until:
		eyes = "eyes_closed"
	_eyes.texture = UiStyle.tex(PART_DIR + eyes + ".svg")
	_mouth.texture = UiStyle.tex(PART_DIR + str(face[1]) + ".svg")
	var prop: String = prop_override if prop_override != "" else RoomActivity.prop_for(activity)
	_prop.texture = UiStyle.item_tex(prop)
	_prop.visible = _prop.texture != null
	if RoomActivity.is_eating(activity):
		_prop.position = Vector2(205, 220)
		_prop.size = Vector2(110, 110)
	elif activity == "watch_tv":
		_prop.position = Vector2(-120, 40)
		_prop.size = Vector2(150, 150)
	else:
		_prop.position = Vector2(200 - 75, 360)
		_prop.size = Vector2(150, 150)
	_zzz.visible = RoomActivity.is_sleeping(activity)
	_sick.visible = SICK_LAYERS.has(sick_look)
	if _sick.visible:
		_sick.texture = UiStyle.tex(PART_DIR + str(SICK_LAYERS[sick_look]))


func react(kind: String, seconds: float = 1.3) -> void:
	match kind:
		"happy", "accepted":
			_react_eyes = "eyes_happy"
			_react_mouth = "mouth_laugh"
			_bounce(36.0)
			if kind == "happy":
				spawn_fx("res://assets/ui/fx_heart.svg", 3)
		"refused", "annoyed":
			_react_eyes = "eyes_angry"
			_react_mouth = "mouth_frown"
			_shake()
		"undecided", "postponed":
			_react_eyes = "eyes_open"
			_react_mouth = "mouth_flat"
			_tilt()
		"sleeping":
			_react_eyes = "eyes_closed"
			_react_mouth = "mouth_o"
		"arrive":
			_react_eyes = "eyes_happy"
			_react_mouth = "mouth_smile"
			_bounce(24.0)
		_:
			return
	_react_until = _t + seconds
	_refresh()


func _bounce(height: float) -> void:
	var tw := create_tween()
	tw.tween_property(_rig, "position:y", -height, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_rig, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _shake() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(_rig, "rotation", 0.09, 0.07)
		tw.tween_property(_rig, "rotation", -0.09, 0.07)
	tw.tween_property(_rig, "rotation", 0.0, 0.07)


func _tilt() -> void:
	var tw := create_tween()
	tw.tween_property(_rig, "rotation", 0.12, 0.2)
	tw.tween_interval(0.6)
	tw.tween_property(_rig, "rotation", 0.0, 0.25)


## Karakterin etrafında yükselip kaybolan küçük görseller (kalp, köpük, kırıntı).
func spawn_fx(path: String, count: int = 4, spread: float = 150.0) -> void:
	var tex: Texture2D = UiStyle.tex(path)
	if tex == null or _fx == null:
		return
	for i in count:
		var s := TextureRect.new()
		s.texture = tex
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var d: float = randf_range(36.0, 64.0)
		s.size = Vector2(d, d)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.position = Vector2(200.0 + randf_range(-spread, spread) - d / 2.0, randf_range(120.0, 400.0))
		s.modulate.a = 0.0
		_fx.add_child(s)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "modulate:a", 1.0, 0.15)
		tw.tween_property(s, "position:y", s.position.y - randf_range(90.0, 170.0), 1.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.0, 0.4).set_delay(0.8)
		tw.chain().tween_callback(s.queue_free)


func _process(delta: float) -> void:
	_t += delta
	if _rig == null:
		return
	var sleeping: bool = RoomActivity.is_sleeping(activity)
	var speed: float = 1.2 if sleeping else 2.4
	var amount: float = 0.025 if sleeping else 0.015
	_rig.scale = Vector2(1.0 - amount * 0.5 * sin(_t * speed), 1.0 + amount * sin(_t * speed))
	if _t >= _blink_at:
		_blink_until = _t + 0.12
		_blink_at = _t + randf_range(2.5, 5.0)
	if sleeping:
		_zzz.position.y = 20.0 + sin(_t * 1.4) * 10.0
		_zzz.modulate.a = 0.6 + 0.4 * sin(_t * 1.4)
	if RoomActivity.is_eating(activity) and randf() < delta * 1.5:
		spawn_fx("res://assets/ui/fx_crumb.svg", 1, 40.0)
	_refresh()


# ------------------------------------------------------------------ giriş

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
			_press_time = _t
		elif _press_time >= 0.0:
			if event.position.distance_to(_press_pos) < 30.0 and _t - _press_time < 0.6:
				tapped.emit()
			_press_time = -1.0
		accept_event()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not interactive or not (data is Dictionary) or not (data as Dictionary).has("item"):
		return false
	_hover_count += 1
	if _hover_count % 6 == 0:
		item_hover.emit(str(data["item"]))
	return true


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_hover_count = 0
	item_dropped.emit(str(data["item"]), str(data.get("activity", "")))
