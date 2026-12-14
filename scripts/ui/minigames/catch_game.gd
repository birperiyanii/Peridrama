class_name CatchGame
extends MiniGame
## Meyve Yakala / Mevsim Şenliği: sepeti parmakla kaydır, düşen eşyaları yakala.
## Yağmur bulutu yakalanırsa seri bozulur ama puan düşmez (ceza yok).
## Çarpışma: eşyanın alt kenarı bu karede yakalama çizgisini geçtiyse ve yatayda sepetin
## içindeyse yakalanmış sayılır (hızlı eşyalar sepetin içinden geçip kaybolmaz).

const POOL := 22
const ITEM_SIZE := 92.0
const BASKET_SIZE := Vector2(210, 126)

var _basket: TextureRect
var _target_x: float = 0.0
var _spawn_timer: float = 0.0
var _combo: int = 0
var _nodes: Array[TextureRect] = []
var _active: Array[bool] = []
var _vel: Array[float] = []
var _spin: Array[float] = []
var _cloud: Array[bool] = []
var _popups: Array[Label] = []
var _popup_i: int = 0
var _cloud_tex: Texture2D
var _textures: Array[Texture2D] = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cloud_tex = UiStyle.tex(MiniGames.icon_path("mg_cloud"))
	for it in items:
		_textures.append(UiStyle.tex(MiniGames.icon_path(str(it))))
	for i in POOL:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(ITEM_SIZE, ITEM_SIZE)
		tr.pivot_offset = tr.size / 2.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.visible = false
		add_child(tr)
		_nodes.append(tr)
		_active.append(false)
		_vel.append(0.0)
		_spin.append(0.0)
		_cloud.append(false)
	_basket = TextureRect.new()
	_basket.texture = UiStyle.tex(MiniGames.icon_path("mg_basket"))
	_basket.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_basket.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_basket.size = BASKET_SIZE
	_basket.pivot_offset = Vector2(BASKET_SIZE.x / 2.0, BASKET_SIZE.y)
	_basket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_basket)
	for i in 6:
		var l := UiStyle.label("", 40, UiStyle.WHITE)
		l.add_theme_color_override("font_outline_color", UiStyle.INK)
		l.add_theme_constant_override("outline_size", 10)
		l.visible = false
		add_child(l)
		_popups.append(l)
	resized.connect(_place_basket)


func _reset() -> void:
	_combo = 0
	_spawn_timer = 0.4
	for i in POOL:
		_active[i] = false
		_nodes[i].visible = false
	_target_x = size.x / 2.0
	_place_basket()


func _basket_y() -> float:
	return size.y - BASKET_SIZE.y - 150.0


func _place_basket() -> void:
	if _basket == null:
		return
	if _target_x <= 0.0:
		_target_x = size.x / 2.0
	_basket.position = Vector2(_target_x - BASKET_SIZE.x / 2.0, _basket_y())


func _process(delta: float) -> void:
	if not running:
		return
	tick_timer(delta)
	# sepet parmağı yumuşakça izler (anlık ışınlanma yerine hızlı yaklaşım)
	var bx: float = _basket.position.x + BASKET_SIZE.x / 2.0
	bx = lerpf(bx, _target_x, minf(1.0, delta * 18.0))
	bx = clampf(bx, BASKET_SIZE.x / 2.0, size.x - BASKET_SIZE.x / 2.0)
	_basket.position = Vector2(bx - BASKET_SIZE.x / 2.0, _basket_y())
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = lerpf(float(def.get("spawn_every", 0.8)), float(def.get("spawn_min", 0.4)), progress())
		_spawn()
	var catch_y: float = _basket_y() + 34.0
	var half_w: float = BASKET_SIZE.x * 0.46
	for i in POOL:
		if not _active[i]:
			continue
		var n: TextureRect = _nodes[i]
		var prev_bottom: float = n.position.y + ITEM_SIZE
		n.position.y += _vel[i] * delta
		n.rotation += _spin[i] * delta
		var bottom: float = n.position.y + ITEM_SIZE
		var cx: float = n.position.x + ITEM_SIZE / 2.0
		if prev_bottom < catch_y and bottom >= catch_y and absf(cx - bx) < half_w:
			_on_catch(i)
		elif n.position.y > size.y:
			if not _cloud[i]:
				_combo = 0
			_release(i)


func _spawn() -> void:
	for i in POOL:
		if _active[i]:
			continue
		var is_cloud: bool = randf() < float(def.get("cloud_chance", 0.0))
		var n: TextureRect = _nodes[i]
		n.texture = _cloud_tex if is_cloud else _textures[randi() % _textures.size()]
		n.position = Vector2(randf_range(10.0, maxf(20.0, size.x - ITEM_SIZE - 10.0)), -ITEM_SIZE)
		n.rotation = 0.0
		n.scale = Vector2.ONE
		n.visible = true
		_active[i] = true
		_cloud[i] = is_cloud
		_vel[i] = lerpf(float(def.get("fall_speed", 320.0)), float(def.get("fall_speed_max", 600.0)), progress()) * randf_range(0.88, 1.15)
		_spin[i] = 0.0 if is_cloud else randf_range(-2.0, 2.0)
		return


func _release(i: int) -> void:
	_active[i] = false
	_nodes[i].visible = false


func _on_catch(i: int) -> void:
	var pos: Vector2 = _nodes[i].position
	_release(i)
	if _cloud[i]:
		_combo = 0
		_shake_basket()
		_popup("Islandı!", pos, UiStyle.BLUE)
		cheer.emit("miss")
		return
	_combo += 1
	var pts: int = 2 if _combo >= 5 else 1
	add_score(pts)
	_popup("+%d" % pts, pos, UiStyle.YELLOW if pts > 1 else UiStyle.WHITE)
	var tw := _basket.create_tween()
	tw.tween_property(_basket, "scale", Vector2(1.12, 0.86), 0.06)
	tw.tween_property(_basket, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _combo == 5:
		cheer.emit("good")
	elif _combo > 0 and _combo % 10 == 0:
		cheer.emit("great")


func _shake_basket() -> void:
	var tw := _basket.create_tween()
	for k in 3:
		tw.tween_property(_basket, "rotation", 0.12, 0.05)
		tw.tween_property(_basket, "rotation", -0.12, 0.05)
	tw.tween_property(_basket, "rotation", 0.0, 0.05)


func _popup(text: String, pos: Vector2, col: Color) -> void:
	var l: Label = _popups[_popup_i]
	_popup_i = (_popup_i + 1) % _popups.size()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.position = pos
	l.visible = true
	l.modulate.a = 1.0
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 80.0, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)


func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseButton and event.pressed:
		_target_x = event.position.x
		accept_event()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_target_x = event.position.x
		accept_event()


## Testler ve ekran görüntüsü için: sepeti doğrudan bir konuma götürür.
func move_basket_to(x: float) -> void:
	_target_x = x
