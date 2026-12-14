class_name BubbleGame
extends MiniGame
## Baloncuk Patlat: aşağıdan yükselen baloncuklara dokun. Altın baloncuk 3 puan.
## Kaçan baloncuk ceza getirmez. Dokunma, dokunulan noktaya en yakın baloncuğu patlatır
## (parmak için cömert bir yarıçapla).

const POOL := 18

var _nodes: Array[TextureRect] = []
var _active: Array[bool] = []
var _speed: Array[float] = []
var _phase: Array[float] = []
var _base_x: Array[float] = []
var _gold: Array[bool] = []
var _radius: Array[float] = []
var _busy: Array[bool] = []      # patlama animasyonu sürerken havuza geri dönmez
var _spawn_timer: float = 0.0
var _t: float = 0.0
var _tex: Texture2D
var _popups: Array[Label] = []
var _popup_i: int = 0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tex = UiStyle.tex("res://assets/ui/fx_bubble.svg")
	for i in POOL:
		var tr := TextureRect.new()
		tr.texture = _tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.visible = false
		add_child(tr)
		_nodes.append(tr)
		_active.append(false)
		_speed.append(0.0)
		_phase.append(0.0)
		_base_x.append(0.0)
		_gold.append(false)
		_radius.append(50.0)
		_busy.append(false)
	for i in 6:
		var l := UiStyle.label("", 40, UiStyle.WHITE)
		l.add_theme_color_override("font_outline_color", UiStyle.INK)
		l.add_theme_constant_override("outline_size", 10)
		l.visible = false
		add_child(l)
		_popups.append(l)


func _reset() -> void:
	_spawn_timer = 0.2
	for i in POOL:
		_active[i] = false
		_nodes[i].visible = false


func _process(delta: float) -> void:
	if not running:
		return
	_t += delta
	tick_timer(delta)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = lerpf(float(def.get("spawn_every", 0.55)), float(def.get("spawn_min", 0.3)), progress())
		_spawn()
	for i in POOL:
		if not _active[i]:
			continue
		var n: TextureRect = _nodes[i]
		n.position.y -= _speed[i] * delta
		n.position.x = _base_x[i] + sin(_t * 2.0 + _phase[i]) * 26.0
		if n.position.y < -n.size.y:
			_active[i] = false
			n.visible = false


func _spawn() -> void:
	for i in POOL:
		if _active[i] or _busy[i]:
			continue
		var gold: bool = randf() < float(def.get("gold_chance", 0.12))
		var r: float = randf_range(46.0, 66.0) * (0.85 if gold else 1.0)
		var n: TextureRect = _nodes[i]
		n.size = Vector2(r * 2.0, r * 2.0)
		_base_x[i] = randf_range(30.0, maxf(40.0, size.x - r * 2.0 - 30.0))
		n.position = Vector2(_base_x[i], size.y + 10.0)
		n.modulate = Color(1.0, 0.85, 0.3) if gold else Color(1, 1, 1)
		n.scale = Vector2.ONE
		n.visible = true
		_active[i] = true
		_gold[i] = gold
		_radius[i] = r
		_phase[i] = randf() * TAU
		_speed[i] = lerpf(float(def.get("rise_speed", 170.0)), float(def.get("rise_speed_max", 330.0)), progress()) * randf_range(0.85, 1.2) * (1.25 if gold else 1.0)
		return


## Bir noktaya dokunma: en yakın baloncuk yarıçapın 1.25 katı içindeyse patlar.
func pop_at(p: Vector2) -> bool:
	var best: int = -1
	var best_d: float = INF
	for i in POOL:
		if not _active[i]:
			continue
		var center: Vector2 = _nodes[i].position + _nodes[i].size / 2.0
		var d: float = center.distance_to(p)
		if d < _radius[i] * 1.25 and d < best_d:
			best_d = d
			best = i
	if best < 0:
		return false
	var pts: int = 3 if _gold[best] else 1
	add_score(pts)
	var n: TextureRect = _nodes[best]
	_active[best] = false
	_busy[best] = true
	_popup("+%d" % pts, n.position + n.size / 2.0, UiStyle.YELLOW if pts > 1 else UiStyle.WHITE)
	n.pivot_offset = n.size / 2.0
	var tw := n.create_tween().set_parallel(true)
	tw.tween_property(n, "scale", Vector2(1.5, 1.5), 0.12)
	tw.tween_property(n, "modulate:a", 0.0, 0.12)
	var idx: int = best
	tw.chain().tween_callback(func() -> void:
		n.visible = false
		_busy[idx] = false)
	if pts > 1:
		cheer.emit("good")
	return true


func _popup(text: String, pos: Vector2, col: Color) -> void:
	var l: Label = _popups[_popup_i]
	_popup_i = (_popup_i + 1) % _popups.size()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.position = pos - Vector2(20, 20)
	l.visible = true
	l.modulate.a = 1.0
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 90.0, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)


func _gui_input(event: InputEvent) -> void:
	if running and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pop_at(event.position)
		accept_event()
