class_name SettingsPanel
extends OverlayPanel
## Ayarlar: görünüm modu, test hızı, (Zamansız Yaşam'da) yaşlanma ve yaşam süresi,
## kaydet, ana menü. Her seçenek simgeli "çip" düğmelerle seçilir.

signal view_mode_changed
signal go_main_menu

const SPEEDS: Array[float] = [1.0, 60.0, 600.0]

var _chip_groups: Dictionary = {}
var _status: Label


func _init() -> void:
	title_text = "Ayarlar"
	title_icon = "res://assets/ui/btn_menu.svg"
	card_color = Color("eef1f6")
	card_height_ratio = 0.8


func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	var view_opts: Array = []
	for m in PSettings.VIEW_MODES:
		view_opts.append([m, PSettings.view_label(m)])
	_section(col, "res://assets/ui/icon_view.svg", "Görünüm",
		"2.5D ve 3D deneyseldir; şimdilik yalnızca oturma odasında.",
		"view", view_opts, PSettings.view_mode_setting(), _on_view)

	var speed_opts: Array = []
	for s in SPEEDS:
		speed_opts.append([str(s), "x%d" % int(s)])
	_section(col, "res://assets/ui/icon_speed.svg", "Test hızı",
		"İhtiyaçlar ve etkinlikler hızlanır; saat ve yaş gerçek zamanla ilerler.",
		"speed", speed_opts, str(GameState.time_scale), _on_speed)

	var c: CharacterData = GameState.character
	if c != null and c.mode == "timeless":
		_section(col, "res://assets/ui/icon_pause.svg", "Yaşlanma", "Zamansız Yaşam: yaşlanmayı durdurabilirsin.",
			"aging", [["run", "Devam"], ["pause", "Durdur"]], "pause" if c.aging_paused else "run", _on_aging)
		var lengths: Array = []
		for d in PConfig.load_json("res://data/configurations/modes.json").get("timeless_life_lengths", [30, 60, 90]):
			lengths.append([str(int(d)), "%d gün" % int(d)])
		_section(col, "res://assets/ui/mode_timeless.svg", "Yaşam süresi",
			"Değiştirince anılar ve ilişkiler korunur, evreler yeniden hesaplanır.",
			"life", lengths, str(int(c.life_total_days)), _on_life)

	var save_btn := UiStyle.pill_button("Kaydet", UiStyle.GREEN, "res://assets/ui/icon_save.svg", 32, 96)
	save_btn.pressed.connect(func() -> void:
		_status.text = "Kaydedildi." if GameState.save_now() else "Kayıt başarısız oldu!")
	col.add_child(save_btn)
	var home_btn := UiStyle.pill_button("Ana menü", UiStyle.YELLOW, "res://assets/ui/icon_home.svg", 32, 96)
	home_btn.pressed.connect(func() -> void: go_main_menu.emit())
	col.add_child(home_btn)
	_status = UiStyle.label("", 24, UiStyle.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)


func _section(parent: Control, icon: String, heading: String, note: String, key: String,
		options: Array, current: String, handler: Callable) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	parent.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(icon)
	ic.custom_minimum_size = Vector2(52, 52)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(ic)
	var h := UiStyle.label(heading, 32)
	h.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(h)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	box.add_child(row)
	var buttons: Array = []
	for opt in options:
		var b := Button.new()
		b.text = str(opt[1])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(124, 76)
		b.add_theme_font_size_override("font_size", 28)
		_style_chip(b, str(opt[0]) == current)
		b.pressed.connect(_on_chip.bind(key, str(opt[0]), handler))
		b.set_meta("value", str(opt[0]))
		row.add_child(b)
		buttons.append(b)
	_chip_groups[key] = buttons
	if note != "":
		var n := UiStyle.label(note, 20, UiStyle.MUTED)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(n)


func _style_chip(b: Button, selected: bool) -> void:
	UiStyle.style_button(b, UiStyle.ORANGE if selected else UiStyle.WHITE, 38, 4)
	b.button_pressed = selected


func _on_chip(key: String, value: String, handler: Callable) -> void:
	var ok: bool = bool(handler.call(value))
	if not ok:
		_status.text = "Bu ayar şu an değiştirilemedi."
	var cur: String = _current(key)
	for b in _chip_groups[key]:
		var btn := b as Button
		_style_chip(btn, str(btn.get_meta("value")) == cur)


func _current(key: String) -> String:
	var c: CharacterData = GameState.character
	match key:
		"view":
			return PSettings.view_mode_setting()
		"speed":
			return str(GameState.time_scale)
		"aging":
			return "pause" if c != null and c.aging_paused else "run"
		"life":
			return str(int(c.life_total_days)) if c != null else ""
	return ""


func _on_view(value: String) -> bool:
	var ok: bool = PSettings.set_view_mode_setting(value)
	view_mode_changed.emit()
	_status.text = "Görünüm: " + PSettings.view_label(value)
	return ok


func _on_speed(value: String) -> bool:
	GameState.set_time_scale(float(value))
	_status.text = "Test hızı x%d" % int(float(value))
	return true


func _on_aging(value: String) -> bool:
	var ok: bool = GameState.set_aging_paused(value == "pause")
	if ok:
		_status.text = "Yaşlanma durduruldu." if value == "pause" else "Yaşlanma devam ediyor."
	return ok or _current("aging") == value


func _on_life(value: String) -> bool:
	var ok: bool = GameState.change_life_length(float(value))
	if ok:
		_status.text = "Yaşam süresi %s gün oldu." % value
	return ok
