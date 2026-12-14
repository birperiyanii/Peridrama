class_name PetView
extends Control
## Evcil hayvanın çizgi görünümü. Katmanlar: yuva arkası (kafes/fanus), kuyruk, gövde,
## kodla çizilen gözler (kırpma, uyku, mutluluk), yuva önü, mama kabı, Zzz ve kalpler.
## Simülasyonu yalnızca okur; dokunma ve mama bırakma sinyallerle dışarı verilir.

signal tapped(pet_id: String)
signal item_dropped(pet_id: String, item: String)

var pet: Dictionary = {}
var species: String = ""
var interactive: bool = true
var base_size: Vector2 = Vector2(300, 300)

var _rig: Control
var _tail: TextureRect
var _body: TextureRect
var _eyes: Control
var _front: TextureRect
var _dish: TextureRect
var _zzz: Label
var _fx: Control
var _t: float = 0.0
var _blink_until: float = 0.0
var _blink_at: float = 1.5
var _react_until: float = 0.0
var _react_kind: String = ""
var _swim_x: float = 0.0
var _swim_dir: float = 1.0
var _press_time: float = -1.0
var _press_pos: Vector2 = Vector2.ZERO


func _init(p_pet: Dictionary = {}) -> void:
	pet = p_pet
	species = str(pet.get("species", ""))


func _ready() -> void:
	var def: Dictionary = PetSim.species_def(species)
	base_size = Vector2(240, 340) if str(def.get("habitat", "floor")) != "floor" else Vector2(300, 300)
	size = base_size
	pivot_offset = Vector2(base_size.x / 2.0, base_size.y)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_rig = Control.new()
	_rig.size = base_size
	_rig.pivot_offset = Vector2(base_size.x / 2.0, base_size.y)
	_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rig)
	if def.has("back"):
		_rig.add_child(_layer(str(def["back"])))
	if str(def.get("tail", "")) != "":
		_tail = _layer(str(def["tail"]))
		var tp: Array = def.get("tail_pivot", [0, 0])
		_tail.pivot_offset = Vector2(float(tp[0]), float(tp[1]))
		_rig.add_child(_tail)
	_body = _layer(str(def.get("art", "")))
	_rig.add_child(_body)
	_eyes = Control.new()
	_eyes.size = base_size
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes.draw.connect(_draw_eyes)
	_rig.add_child(_eyes)
	if def.has("front"):
		_front = _layer(str(def["front"]))
		add_child(_front)
	_dish = _layer("res://assets/pets/pet_dish.svg")
	_dish.size = Vector2(110, 55)
	_dish.position = Vector2(base_size.x * 0.62, base_size.y - 50.0)
	_dish.visible = false
	add_child(_dish)
	_zzz = UiStyle.label("Z z z", 34, UiStyle.WHITE)
	_zzz.add_theme_color_override("font_outline_color", UiStyle.INK)
	_zzz.add_theme_constant_override("outline_size", 8)
	_zzz.position = Vector2(base_size.x * 0.62, 10.0)
	_zzz.visible = false
	add_child(_zzz)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)


func _layer(path: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = UiStyle.tex(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = base_size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func habitat() -> String:
	return str(PetSim.species_def(species).get("habitat", "floor"))


## Kısa tepki: "happy" (zıplar, kalp), "annoyed" (sallanır), "shy" (küçülür), "eat".
func react(kind: String, seconds: float = 1.2) -> void:
	_react_kind = kind
	_react_until = _t + seconds
	match kind:
		"happy", "accepted":
			spawn_fx("res://assets/ui/fx_heart.svg", 4)
			var tw := _rig.create_tween()
			tw.tween_property(_rig, "position:y", -36.0, 0.14).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_rig, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		"annoyed", "refused":
			var tw2 := _rig.create_tween()
			for i in 3:
				tw2.tween_property(_rig, "position:x", 10.0, 0.05)
				tw2.tween_property(_rig, "position:x", -10.0, 0.05)
			tw2.tween_property(_rig, "position:x", 0.0, 0.05)
		"shy":
			var tw3 := _rig.create_tween()
			tw3.tween_property(_rig, "scale", Vector2(0.9, 0.85), 0.15)
			tw3.tween_property(_rig, "scale", Vector2.ONE, 0.4)
		"clean":
			spawn_fx("res://assets/ui/fx_bubble.svg", 8)


func spawn_fx(path: String, count: int = 4) -> void:
	var tex: Texture2D = UiStyle.tex(path)
	if tex == null:
		return
	for i in count:
		var s := TextureRect.new()
		s.texture = tex
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var d: float = randf_range(30.0, 52.0)
		s.size = Vector2(d, d)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.position = Vector2(base_size.x / 2.0 + randf_range(-90.0, 90.0) - d / 2.0, randf_range(40.0, base_size.y * 0.6))
		_fx.add_child(s)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position:y", s.position.y - randf_range(70.0, 130.0), 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.0, 0.4).set_delay(0.7)
		tw.chain().tween_callback(s.queue_free)


func _process(delta: float) -> void:
	_t += delta
	if _rig == null:
		return
	var act: String = str(pet.get("activity", "idle"))
	var sleeping: bool = act == "sleep"
	var happy: bool = act == "play" or act == "sing" or (_t < _react_until and _react_kind in ["happy", "accepted"])
	# nefes
	var amt: float = 0.02 if sleeping else 0.012
	var spd: float = 1.3 if sleeping else 2.6
	if not (species == "fish"):
		_rig.scale = Vector2(1.0 - amt * 0.5 * sin(_t * spd), 1.0 + amt * sin(_t * spd))
	# kuyruk sallama (oyunda ve mutluyken hızlı)
	if _tail != null:
		var wag_speed: float = 0.0 if sleeping else (12.0 if happy else 3.0)
		var wag_amp: float = 0.0 if sleeping else (0.35 if happy else 0.12)
		_tail.rotation = sin(_t * wag_speed) * wag_amp
	# oyun: zıplama
	if act == "play" and _t >= _react_until:
		_rig.position.y = -absf(sin(_t * 6.0)) * 24.0
	elif act == "wander" and _t >= _react_until:
		_rig.position.x = sin(_t * 0.8) * 30.0
	elif _t >= _react_until and not sleeping:
		_rig.position = _rig.position.lerp(Vector2.ZERO, minf(1.0, delta * 6.0))
	# balık fanusta yüzer, kuş tüner/zıplar
	if species == "fish":
		var speed: float = 10.0 if sleeping else (55.0 if act == "swim" else 28.0)
		_swim_x += _swim_dir * speed * delta
		if absf(_swim_x) > 46.0:
			_swim_dir = -_swim_dir
			_swim_x = clampf(_swim_x, -46.0, 46.0)
		_body.position = Vector2(_swim_x, sin(_t * 1.7) * 8.0)
		_body.scale = Vector2(_swim_dir, 1.0)
		_body.pivot_offset = Vector2(base_size.x / 2.0 + 9.0, 206.0)
		_eyes.position = _body.position
		_eyes.scale = _body.scale
		_eyes.pivot_offset = _body.pivot_offset
	elif species == "bird" and act == "sing":
		_body.position.y = -absf(sin(_t * 7.0)) * 10.0
		_eyes.position.y = _body.position.y
	if _t >= _blink_at:
		_blink_until = _t + 0.13
		_blink_at = _t + randf_range(2.5, 5.0)
	_zzz.visible = sleeping
	if sleeping:
		_zzz.modulate.a = 0.55 + 0.45 * sin(_t * 1.4)
		_zzz.position.y = 10.0 + sin(_t * 1.4) * 8.0
	_dish.visible = act == "eat" and habitat() == "floor"
	if act == "eat" and randf() < delta * 1.2:
		spawn_fx("res://assets/ui/fx_crumb.svg", 1)
	_eyes.queue_redraw()


func _draw_eyes() -> void:
	var def: Dictionary = PetSim.species_def(species)
	var r: float = float(def.get("eye_r", 10.0))
	var act: String = str(pet.get("activity", "idle"))
	var mood: String = PetSim.mood(pet)
	var closed: bool = act == "sleep" or _t < _blink_until
	var happy: bool = act == "play" or act == "sing" or (_t < _react_until and _react_kind in ["happy", "accepted"])
	var annoyed: bool = _t < _react_until and _react_kind in ["annoyed", "refused"]
	for e in def.get("eyes", []):
		var c := Vector2(float(e[0]), float(e[1]))
		if closed:
			_eyes.draw_arc(c + Vector2(0, -r * 0.2), r * 0.9, 0.15 * PI, 0.85 * PI, 10, UiStyle.INK, maxf(3.0, r * 0.45), true)
		elif happy:
			_eyes.draw_arc(c + Vector2(0, r * 0.4), r * 0.9, 1.15 * PI, 1.85 * PI, 10, UiStyle.INK, maxf(3.0, r * 0.45), true)
		elif annoyed:
			_eyes.draw_line(c + Vector2(-r, -r * 0.2), c + Vector2(r, r * 0.3), UiStyle.INK, maxf(3.0, r * 0.45), true)
		else:
			var ry: float = r * (0.75 if mood == "sad" or mood == "hungry" else 1.0)
			_draw_ellipse(c, r * 0.8, ry, UiStyle.INK)
			_eyes.draw_circle(c + Vector2(r * 0.3, -r * 0.35), r * 0.32, UiStyle.WHITE)
			if mood == "sad" or mood == "hungry":
				_eyes.draw_line(c + Vector2(-r, -r * 1.4), c + Vector2(r * 0.6, -r * 1.7), UiStyle.INK, 3.0, true)


func _draw_ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	_eyes.draw_colored_polygon(pts, col)


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_time = _t
			_press_pos = event.position
		elif _press_time >= 0.0:
			if event.position.distance_to(_press_pos) < 30.0 and _t - _press_time < 0.6:
				tapped.emit(str(pet.get("id", "")))
			_press_time = -1.0
		accept_event()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return interactive and data is Dictionary and (data as Dictionary).has("item") \
		and ItemDB.category(str(data["item"])) == "pet_food"


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	item_dropped.emit(str(pet.get("id", "")), str(data["item"]))
