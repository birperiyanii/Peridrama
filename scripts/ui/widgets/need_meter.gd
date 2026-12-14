class_name NeedMeter
extends Control
## Yuvarlak ihtiyaç göstergesi: beyaz daire, renkli halka (değer), ortada simge, altta ad.
## Değer düşükse hafifçe nabız gibi atar.

const ICONS: Dictionary = {
	"hunger": "res://assets/ui/need_hunger.svg",
	"energy": "res://assets/ui/need_energy.svg",
	"hygiene": "res://assets/ui/need_hygiene.svg",
	"social": "res://assets/ui/need_social.svg",
	"fun": "res://assets/ui/need_fun.svg",
	"health": "res://assets/ui/need_health.svg",
}
const SHORT_LABELS: Dictionary = {
	"hunger": "Açlık", "energy": "Enerji", "hygiene": "Temizlik",
	"social": "Sohbet", "fun": "Eğlence", "health": "Sağlık",
}

var need_id: String = ""
var value: float = 100.0:
	set(v):
		value = clampf(v, 0.0, 100.0)
		queue_redraw()

var _icon: TextureRect
var _label: Label
var _diameter: float = 92.0
var _t: float = 0.0


func _init(p_need: String = "", p_diameter: float = 92.0) -> void:
	need_id = p_need
	_diameter = p_diameter


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_diameter, _diameter + 30)
	_icon = TextureRect.new()
	_icon.texture = UiStyle.tex(str(ICONS.get(need_id, "")))
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner: float = _diameter * 0.6
	_icon.position = Vector2((_diameter - inner) / 2.0, (_diameter - inner) / 2.0)
	_icon.size = Vector2(inner, inner)
	_icon.pivot_offset = _icon.size / 2.0
	add_child(_icon)
	_label = UiStyle.label(str(SHORT_LABELS.get(need_id, need_id)), 18, UiStyle.WHITE)
	_label.add_theme_color_override("font_outline_color", UiStyle.INK)
	_label.add_theme_constant_override("outline_size", 7)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-20, _diameter + 2)
	_label.size = Vector2(_diameter + 40, 28)
	add_child(_label)


func _process(delta: float) -> void:
	if value < 25.0:
		_t += delta
		_icon.scale = Vector2.ONE * (1.0 + 0.08 * absf(sin(_t * 5.0)))
	elif _icon.scale != Vector2.ONE:
		_icon.scale = Vector2.ONE


func _draw() -> void:
	var r: float = _diameter / 2.0
	var c := Vector2(r, r)
	draw_circle(c + Vector2(0, 4), r, UiStyle.SHADOW, true, -1.0, true)
	draw_circle(c, r, UiStyle.WHITE, true, -1.0, true)
	var ring_r: float = r - 9.0
	draw_arc(c, ring_r, 0.0, TAU, 48, UiStyle.TRACK, 11.0, true)
	if value > 0.5:
		var end: float = -PI / 2.0 + TAU * value / 100.0
		draw_arc(c, ring_r, -PI / 2.0, end, 48, UiStyle.value_color(value), 11.0, true)
	draw_circle(c, r, UiStyle.INK, false, 4.0, true)
