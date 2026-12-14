class_name UiStyle
extends RefCounted
## Peridrama'nın ortak görsel dili: yumuşak renkler, kalın koyu çerçeve, alt gölge,
## yuvarlak düğmeler (Tom/Pou tarzı). Bütün ekranlar buradaki yardımcıları kullanır.

const INK := Color("3b2a24")
const PAPER := Color("fff8ee")
const WHITE := Color("ffffff")
const MUTED := Color("8a6f62")
const SHADOW := Color(0.23, 0.16, 0.14, 0.30)
const GREEN := Color("6cc070")
const YELLOW := Color("ffc145")
const RED := Color("ff6b6b")
const ORANGE := Color("ff8a65")
const PINK := Color("ff9aa2")
const BLUE := Color("8fd3ff")
const PURPLE := Color("c4a7ff")
const TRACK := Color("eadfd8")

const FONT_PATH := "res://assets/fonts/Nunito.ttf"

static var _font: Font = null
static var _theme: Theme = null
static var _tex_cache: Dictionary = {}


## Yazı tipi: Nunito (CI'da indirilir) varsa onu, yoksa Godot'nun varsayılanını kalın kullanır.
static func font() -> Font:
	if _font != null:
		return _font
	var fv := FontVariation.new()
	if ResourceLoader.exists(FONT_PATH):
		fv.base_font = load(FONT_PATH)
		var ts: TextServer = TextServerManager.get_primary_interface()
		fv.variation_opentype = {ts.name_to_tag("wght"): 800}
	else:
		fv.base_font = ThemeDB.fallback_font
		fv.variation_embolden = 0.6
	_font = fv
	return _font


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	t.set_stylebox("normal", "Button", box(WHITE))
	t.set_stylebox("hover", "Button", box(WHITE.darkened(0.03)))
	t.set_stylebox("pressed", "Button", box(WHITE.darkened(0.08), 28, 5, 2))
	t.set_stylebox("disabled", "Button", box(Color("ece6e2")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(PAPER))
	var le := box(WHITE, 26, 5, 4)
	le.content_margin_left = 24
	le.content_margin_right = 24
	t.set_stylebox("normal", "LineEdit", le)
	var le_focus := le.duplicate() as StyleBoxFlat
	le_focus.border_color = ORANGE
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("caret_color", "LineEdit", INK)
	t.set_font_size("font_size", "LineEdit", 34)
	var track := box(TRACK, 12, 4, 0)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", track)
	var filled := box(ORANGE, 12, 4, 0)
	filled.content_margin_top = 8
	filled.content_margin_bottom = 8
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", tex("res://assets/ui/slider_knob.svg"))
	t.set_icon("grabber_highlight", "HSlider", tex("res://assets/ui/slider_knob.svg"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK, 0.25)
	sb.set_corner_radius_all(6)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	_theme = t
	return _theme


## Kalın çerçeveli, alt gölgeli yuvarlak kutu.
static func box(bg: Color, radius: int = 28, border: int = 5, shadow: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = INK
	if shadow > 0:
		s.shadow_color = SHADOW
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, shadow)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.anti_aliasing = true
	return s


static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	else:
		push_warning("Görsel bulunamadı: %s" % path)
	_tex_cache[path] = t
	return t


static func item_tex(item_id: String) -> Texture2D:
	if item_id == "":
		return null
	return tex("res://assets/items/%s.svg" % item_id)


static func label(text: String, font_size: int = 28, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Beyaz, koyu kenarlı başlık yazısı (oyun logosu tarzı).
static func title(text: String, font_size: int = 64) -> Label:
	var l := label(text, font_size, WHITE)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(8, font_size / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func style_button(b: Button, bg: Color, radius: int = 32, shadow: int = 6) -> void:
	b.add_theme_stylebox_override("normal", box(bg, radius, 5, shadow))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.06), radius, 5, shadow))
	var pressed := box(bg.darkened(0.08), radius, 5, 2)
	pressed.content_margin_top += 4
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", box(bg.lerp(Color("dcd6d2"), 0.65), radius, 5, shadow))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Büyük, renkli, yazılı düğme.
static func pill_button(text: String, bg: Color, icon_path: String = "", font_size: int = 34, min_h: int = 100) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", font_size)
	style_button(b, bg, int(min_h / 2.0))
	if icon_path != "":
		b.icon = tex(icon_path)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(min_h * 0.6))
		b.add_theme_constant_override("h_separation", 14)
	return b


## Yuvarlak simge düğmesi.
static func round_button(icon: Texture2D, size: int = 104, bg: Color = WHITE) -> Button:
	var b := Button.new()
	b.icon = icon
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(size, size)
	style_button(b, bg, int(size / 2.0))
	for side in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(side) as StyleBoxFlat
		var m: float = size * 0.17
		sb.content_margin_left = m
		sb.content_margin_right = m
		sb.content_margin_top = m + (4.0 if side == "pressed" else 0.0)
		sb.content_margin_bottom = m
	return b


static func panel(bg: Color = PAPER, radius: int = 36) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(bg, radius, 5, 8)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", sb)
	return p


## İhtiyaç değerine göre renk (yeşil → sarı → kırmızı).
static func value_color(v: float) -> Color:
	if v >= 60.0:
		return GREEN
	if v >= 30.0:
		return YELLOW
	return RED


## Küçük "zıplama" efekti.
static func pop(node: Control, strength: float = 0.12) -> void:
	if node == null or not node.is_inside_tree():
		return
	node.pivot_offset = node.size / 2.0
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2.ONE * (1.0 + strength), 0.08)
	tw.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Türkçe ilgi eki: "Peri" → "Peri'nin", "Can" → "Can'ın", "Ece" → "Ece'nin", "Umut" → "Umut'un".
static func genitive(name: String) -> String:
	var n: String = name.strip_edges()
	if n == "":
		return ""
	var lower: String = n.to_lower()
	var vowels: String = "aeıioöuü"
	var last_vowel: String = "e"
	for i in range(lower.length() - 1, -1, -1):
		if vowels.find(lower[i]) >= 0:
			last_vowel = lower[i]
			break
	var v: String = {"a": "ı", "ı": "ı", "e": "i", "i": "i", "o": "u", "u": "u", "ö": "ü", "ü": "ü"}.get(last_vowel, "i")
	var ends_vowel: bool = vowels.find(lower[lower.length() - 1]) >= 0
	return "%s'%s%sn" % [n, "n" if ends_vowel else "", v]


static func pick(lines: Array) -> String:
	if lines.is_empty():
		return ""
	return str(lines[randi() % lines.size()])


static func dialogue(key: String) -> String:
	var d: Dictionary = PConfig.load_json("res://data/configurations/dialogue.json")
	return pick(d.get(key, []))
