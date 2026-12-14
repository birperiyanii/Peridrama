class_name ItemButton
extends Button
## Odadaki eşya düğmesi. "tap" modunda dokununca öneri verir; "drag" modunda eşya
## sürüklenip karakterin üstüne bırakılır (yemek ağzına, sabun üstüne).

signal item_tapped(item: String, activity: String, mode: String)

var item: String = ""
var activity: String = ""
var mode: String = "tap"
var _badge: Label


func _init(p_item: String = "", p_activity: String = "", p_mode: String = "tap", p_size: int = 108) -> void:
	item = p_item
	activity = p_activity
	mode = p_mode
	icon = UiStyle.item_tex(item)
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(p_size, p_size)
	var bg: Color = Color("fff3d6") if mode == "drag" else UiStyle.WHITE
	UiStyle.style_button(self, bg, int(p_size / 2.0))
	for side in ["normal", "hover", "pressed", "disabled"]:
		var sb := get_theme_stylebox(side) as StyleBoxFlat
		sb.content_margin_left = p_size * 0.15
		sb.content_margin_right = p_size * 0.15
		sb.content_margin_top = p_size * 0.15 + (4.0 if side == "pressed" else 0.0)
		sb.content_margin_bottom = p_size * 0.15
	pressed.connect(func() -> void: item_tapped.emit(item, activity, mode))


## Sağ üst köşede adet rozeti (ör. buzdolabındaki yiyecek sayısı). -1 gizler.
func set_badge(n: int) -> void:
	if _badge == null:
		_badge = UiStyle.label("", 22, UiStyle.WHITE)
		_badge.add_theme_color_override("font_outline_color", UiStyle.INK)
		_badge.add_theme_constant_override("outline_size", 8)
		_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge.size = Vector2(44, 34)
		_badge.position = Vector2(custom_minimum_size.x - 40, -6)
		add_child(_badge)
	_badge.visible = n >= 0
	_badge.text = str(n)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if mode != "drag" or disabled:
		return null
	var holder := Control.new()
	var pic := TextureRect.new()
	pic.texture = icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size = Vector2(130, 130)
	pic.position = Vector2(-65, -65)
	holder.add_child(pic)
	set_drag_preview(holder)
	return {"item": item, "activity": activity}
