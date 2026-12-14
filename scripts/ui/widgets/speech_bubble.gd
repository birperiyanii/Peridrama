class_name SpeechBubble
extends Control
## Konuşma / düşünce balonu. "speech" kuyruklu üçgen, "thought" küçük dairelerle çizilir.
## show_text() ile görünür, süre dolunca kendiliğinden kaybolur.

var style: String = "speech"     # "speech" | "thought"
var tail_left: bool = true

var _panel: PanelContainer
var _icon: TextureRect
var _label: Label
var _tail: Control
var _hide_at: float = 0.0
var _clock: float = 0.0


func _init(p_style: String = "speech") -> void:
	style = p_style


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_tail = Control.new()
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)
	add_child(_tail)
	_panel = PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 30, 5, 5)
	sb.content_margin_left = 20
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(48, 48)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	_label = UiStyle.label("", 26)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(0, 0)
	row.add_child(_label)


func _process(delta: float) -> void:
	_clock += delta
	if visible and _hide_at > 0.0 and _clock >= _hide_at:
		_hide_at = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func() -> void: visible = false)


func show_text(text: String, icon: Texture2D = null, seconds: float = 2.6, max_width: float = 330.0) -> void:
	_label.text = text
	_icon.texture = icon
	_icon.visible = icon != null
	_label.custom_minimum_size = Vector2(0, 0)
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var natural: float = _label.get_minimum_size().x
	if natural > max_width:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size = Vector2(max_width, 0)
	_panel.reset_size()
	_panel.size = _panel.get_combined_minimum_size()
	size = _panel.size + Vector2(0, 34)
	_tail.position = Vector2.ZERO
	_tail.size = size
	_tail.queue_redraw()
	modulate.a = 0.0
	visible = true
	scale = Vector2(0.85, 0.85)
	pivot_offset = Vector2(size.x * (0.2 if tail_left else 0.8), size.y)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hide_at = _clock + seconds if seconds > 0.0 else 0.0


func hide_now() -> void:
	visible = false
	_hide_at = 0.0


func _draw_tail() -> void:
	var h: float = _panel.size.y
	var x: float = _panel.size.x * (0.22 if tail_left else 0.78)
	if style == "thought":
		for i in 2:
			var r: float = 11.0 - 4.0 * i
			var p := Vector2(x - (12.0 + 12.0 * i) * (1.0 if tail_left else -1.0), h + 10.0 + 14.0 * i)
			_tail.draw_circle(p, r + 4.0, UiStyle.INK, true, -1.0, true)
			_tail.draw_circle(p, r, UiStyle.WHITE, true, -1.0, true)
	else:
		var dir: float = -1.0 if tail_left else 1.0
		var pts := PackedVector2Array([
			Vector2(x - 18.0, h - 6.0), Vector2(x + 18.0, h - 6.0), Vector2(x + 26.0 * dir, h + 28.0)])
		_tail.draw_colored_polygon(pts, UiStyle.WHITE)
		_tail.draw_polyline(PackedVector2Array([pts[0], pts[2], pts[1]]), UiStyle.INK, 5.0, true)
