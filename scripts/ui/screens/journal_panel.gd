class_name JournalPanel
extends OverlayPanel
## Günlük: çizgili defter sayfası. Her sayfada bir giriş; oklarla sayfa çevrilir.
## Günlük karakterindir: oyuncu okur, değiştiremez.

var _page_box: Control
var _date: Label
var _text: Label
var _counter: Label
var _prev: Button
var _next: Button
var _index: int = 0
var _entries: Array = []
var _mode: String = "journal"
var _tabs: Dictionary = {}


func _init() -> void:
	title_text = "Günlük"
	title_icon = "res://assets/ui/btn_journal.svg"
	card_color = Color("ffe3e6")


func _build() -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	content.add_child(tabs)
	for t in [["journal", "Günlük"], ["dreams", "Rüyalar"]]:
		var b := UiStyle.pill_button(str(t[1]), UiStyle.WHITE, "", 24, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = str(t[0])
		b.pressed.connect(func() -> void: show_mode(id))
		tabs.add_child(b)
		_tabs[id] = b
	var paper := PanelContainer.new()
	var sb := UiStyle.box(Color("fffdf6"), 24, 5, 4)
	sb.content_margin_left = 70
	sb.content_margin_right = 30
	sb.content_margin_top = 28
	sb.content_margin_bottom = 28
	paper.add_theme_stylebox_override("panel", sb)
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	paper.draw.connect(_draw_lines.bind(paper))
	content.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	paper.add_child(col)
	_date = UiStyle.label("", 26, Color("c0505f"))
	col.add_child(_date)
	_text = UiStyle.label("", 30)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_constant_override("line_spacing", 10)
	col.add_child(_text)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 30)
	content.add_child(nav)
	_prev = UiStyle.round_button(UiStyle.tex("res://assets/ui/icon_prev.svg"), 88)
	_prev.pressed.connect(func() -> void: _show(_index - 1))
	nav.add_child(_prev)
	_counter = UiStyle.label("", 28)
	_counter.custom_minimum_size = Vector2(140, 0)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(_counter)
	_next = UiStyle.round_button(UiStyle.tex("res://assets/ui/icon_next.svg"), 88)
	_next.pressed.connect(func() -> void: _show(_index + 1))
	nav.add_child(_next)
	show_mode("journal")


## "journal" (günlük sayfaları) ya da "dreams" (rüya günlüğü).
func show_mode(mode: String) -> void:
	_mode = mode
	var c: CharacterData = GameState.character
	_entries = (c.dreams if mode == "dreams" else c.journal).duplicate() if c != null else []
	_entries.reverse()
	for k in _tabs.keys():
		UiStyle.style_button(_tabs[k], Color("ffb3c1") if k == mode else UiStyle.WHITE, 31, 4)
	_show(0)


func _show(i: int) -> void:
	var name_text: String = GameState.character.display_name if GameState.character != null else ""
	if _entries.is_empty():
		_date.text = "Boş sayfa"
		_text.text = ("%s henüz bir rüya anlatmadı.\nUyuyup uyandığında anlatacak." if _mode == "dreams" \
			else "%s henüz günlüğüne bir şey yazmadı.\nGün bitince ya da sen yokken yazacak.") % name_text
		_counter.text = "0 / 0"
		_prev.disabled = true
		_next.disabled = true
		return
	_index = clampi(i, 0, _entries.size() - 1)
	var e: Dictionary = _entries[_index]
	var d: Dictionary = LifeClock.local_datetime(float(e.get("t", 0.0)))
	var tag: String = ""
	if _mode == "dreams":
		tag = "  · rüya: " + DreamWriter.kind_label(str(e.get("kind", "")))
	else:
		tag = {"away": "  · sen yokken", "reflection": "  · kendime dair", "final": "  · son günler",
			"pet_lost": "  · veda"}.get(str(e.get("kind", "")), "")
	_date.text = "%02d.%02d.%d  %02d:%02d%s" % [int(d["day"]), int(d["month"]), int(d["year"]),
		int(d["hour"]), int(d["minute"]), tag]
	_text.text = str(e.get("text", ""))
	_counter.text = "%d / %d" % [_index + 1, _entries.size()]
	_prev.disabled = _index == 0
	_next.disabled = _index >= _entries.size() - 1


func _draw_lines(paper: PanelContainer) -> void:
	var line_col := Color("bcd6f0")
	var y: float = 84.0
	while y < paper.size.y - 20.0:
		paper.draw_line(Vector2(20, y), Vector2(paper.size.x - 20, y), line_col, 2.0)
		y += 44.0
	paper.draw_line(Vector2(52, 10), Vector2(52, paper.size.y - 10), Color("ff9aa2"), 3.0)
