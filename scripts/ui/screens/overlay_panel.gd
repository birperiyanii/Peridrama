class_name OverlayPanel
extends Control
## Ekranın üstünde açılan kart: karartılmış arka plan, başlık (simge + yazı), kapat düğmesi
## ve içerik alanı. Günlük, Albüm, Ayarlar ve "Sen yokken" bundan türer.

signal closed

var title_text: String = ""
var title_icon: String = ""
var card_color: Color = UiStyle.PAPER
var card_height_ratio: float = 0.78

var content: VBoxContainer
var _card: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_card = UiStyle.panel(card_color, 40)
	center.add_child(_card)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	_card.add_child(outer)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	outer.add_child(header)
	if title_icon != "":
		var ic := TextureRect.new()
		ic.texture = UiStyle.tex(title_icon)
		ic.custom_minimum_size = Vector2(64, 64)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header.add_child(ic)
	var t := UiStyle.label(title_text, 38)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(t)
	var close_btn := UiStyle.round_button(UiStyle.tex("res://assets/ui/icon_close.svg"), 76, UiStyle.PINK)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content)
	resized.connect(_fit)
	_build()
	_fit()
	_card.pivot_offset = _card.size / 2.0
	_card.scale = Vector2(0.9, 0.9)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fit() -> void:
	if _card == null:
		return
	_card.custom_minimum_size = Vector2(minf(size.x - 40.0, 680.0), size.y * card_height_ratio)
	_card.pivot_offset = _card.custom_minimum_size / 2.0


## Alt sınıflar içeriği burada kurar (content kabına ekler).
func _build() -> void:
	pass


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()


func close() -> void:
	closed.emit()
	queue_free()
