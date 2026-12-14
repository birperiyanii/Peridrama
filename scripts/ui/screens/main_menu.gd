extends Control
## Giriş ekranı: logo, karakter, 3 kayıt yuvası kartı → mod seçimi (6 mod) → karakter oluşturma.
## Dolu bir yuvada yeni yaşam başlatılamaz (kullanıcı verisi asla sessizce ezilmez).

const HOME := "res://scenes/main/home.tscn"
const MODES_PATH := "res://data/configurations/modes.json"
const HAIR := ["#2b1d18", "#4a3123", "#8a5a3b", "#d9b45a", "#a3472a", "#7d8396"]
const SKIN := ["#fbe3cf", "#f6d5b8", "#e0aa7e", "#b97f55", "#8d5a3b"]
const TRAITS := [
	["extraversion", "Sakin", "Sosyal", "res://assets/ui/need_social.svg"],
	["curiosity", "Temkinli", "Meraklı", "res://assets/ui/need_fun.svg"],
	["courage", "Tedbirli", "Cesur", "res://assets/ui/need_health.svg"],
]

var page: String = "title"
var _slot: int = 1
var _mode: String = "classic"
var _page_root: Control
var _preview: CartoonCharacter
var _look: Dictionary = {"skin_color": "#f6d5b8", "hair_color": "#4a3123", "hair_style": "short", "shirt": "shirt_coral", "pattern": "", "accessory": ""}
const START_SHIRTS := ["shirt_coral", "shirt_mint", "shirt_lavender", "shirt_sun"]
const HAIR_STYLES := [["short", "Kısa"], ["long", "Uzun"], ["curly", "Kıvırcık"], ["bun", "Topuz"]]
var _name_edit: LineEdit
var _sliders: Dictionary = {}
var _life_days: int = 30
var _origin: String = "biological"
var _start_age: float = 0.0
var _info: Label
var _age_label: Label


func _ready() -> void:
	theme = UiStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_page_root = Control.new()
	_page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page_root)
	for i in range(1, SaveManager.MAX_SLOTS + 1):
		if SaveManager.slot_exists(i):
			_slot = i
			break
	show_title()


func _build_background() -> void:
	var sky := SkyView.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.hour = LifeClock.local_hour(Time.get_unix_time_from_system())
	add_child(sky)
	var bg := TextureRect.new()
	bg.texture = UiStyle.tex("res://assets/environments/room_garden.svg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


func _clear() -> void:
	for c in _page_root.get_children():
		c.queue_free()
	_preview = null


func _page_column(top_margin: int = 40) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 26)
	m.add_theme_constant_override("margin_top", top_margin)
	m.add_theme_constant_override("margin_bottom", 26)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_root.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)
	return col


func _preview_box(height: float, char_scale: float, appearance: Dictionary, stage: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, height)
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview = CartoonCharacter.new()
	holder.add_child(_preview)
	_preview.setup(appearance)
	_preview.set_stage(stage)
	_preview.scale = Vector2.ONE * char_scale * _preview.stage_scale()
	var ch := _preview
	holder.resized.connect(func() -> void:
		ch.position = Vector2(holder.size.x / 2.0 - 200.0, holder.size.y - 520.0))
	ch.tapped.connect(func() -> void: ch.react("happy"))
	return holder


# ------------------------------------------------------------------ 1) giriş

func show_title() -> void:
	page = "title"
	_clear()
	var col := _page_column(50)
	col.add_child(UiStyle.title("Peridrama", 104))
	var tag_row := HBoxContainer.new()
	tag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(tag_row)
	var tag := UiStyle.panel(UiStyle.WHITE, 30)
	var tl := UiStyle.label("Bir hayatı yönetmiyorsun.\nBir hayatın büyümesine tanıklık ediyorsun.", 23)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_child(tl)
	tag_row.add_child(tag)

	var info: Dictionary = SaveManager.slot_info(_slot)
	var look: Dictionary = _look
	var stage: String = "childhood"
	if bool(info.get("valid", false)):
		var c: CharacterData = SaveManager.load_slot(_slot)
		if c != null:
			look = c.appearance
			stage = c.stage(Time.get_unix_time_from_system())
	col.add_child(_preview_box(380, 0.85, look, stage))

	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 14)
	col.add_child(slots)
	for i in range(1, SaveManager.MAX_SLOTS + 1):
		slots.add_child(_slot_card(i))

	if bool(info.get("valid", false)):
		var cont := UiStyle.pill_button("Devam et", UiStyle.GREEN, "res://assets/ui/icon_play.svg", 40, 116)
		cont.pressed.connect(_on_continue)
		col.add_child(cont)
	elif bool(info.get("exists", false)):
		var bad := UiStyle.label("Bu yuvadaki kayıt okunamadı. Dosya silinmedi, korunuyor.", 24, UiStyle.RED)
		bad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(bad)
	else:
		var new_btn := UiStyle.pill_button("Yeni yaşam", UiStyle.ORANGE, "res://assets/ui/mode_dream_child.svg", 40, 116)
		new_btn.pressed.connect(show_modes)
		col.add_child(new_btn)
	if not LifeArchive.list().is_empty():
		var arch := UiStyle.pill_button("Yaşam Arşivi", Color("e9ddff"), "res://assets/ui/app_archive.svg", 28, 80)
		arch.pressed.connect(open_archive)
		col.add_child(arch)
	_info = UiStyle.label("", 24, UiStyle.RED)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_info)


func open_archive() -> void:
	add_child(ArchivePanel.new())


func _slot_card(i: int) -> Control:
	var info: Dictionary = SaveManager.slot_info(i)
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 150)
	b.clip_text = true
	var selected: bool = i == _slot
	UiStyle.style_button(b, Color("fff3d6") if selected else UiStyle.WHITE, 30, 6)
	if selected:
		for s in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(s) as StyleBoxFlat
			sb.border_color = UiStyle.ORANGE
			sb.set_border_width_all(7)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	b.add_child(col)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(0, 62)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ic)
	var name_l := UiStyle.label("", 24)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	col.add_child(name_l)
	var sub := UiStyle.label("", 17, UiStyle.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	if bool(info.get("valid", false)):
		var c: CharacterData = SaveManager.load_slot(i)
		ic.texture = UiStyle.tex(str(_mode_def(c.mode).get("icon", "")))
		name_l.text = str(info["name"])
		sub.text = str(info["stage"])
	elif bool(info.get("exists", false)):
		ic.texture = UiStyle.tex("res://assets/ui/icon_lock.svg")
		name_l.text = "Okunamadı"
		sub.text = "Yuva %d" % i
	else:
		ic.texture = UiStyle.tex("res://assets/ui/mode_dream_child.svg")
		ic.modulate.a = 0.35
		name_l.text = "Boş"
		sub.text = "Yuva %d" % i
	b.pressed.connect(func() -> void:
		_slot = i
		show_title())
	return b


func _on_continue() -> void:
	if GameState.continue_game(_slot):
		get_tree().change_scene_to_file(HOME)
	elif _info != null:
		_info.text = "Kayıt yüklenemedi."


# ------------------------------------------------------------------ 2) mod seçimi

func show_modes() -> void:
	page = "modes"
	_clear()
	var col := _page_column(30)
	col.add_child(_header("Bir yaşam seç", show_title))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for m in PConfig.load_json(MODES_PATH).get("modes", []):
		grid.add_child(_mode_card(m))
	var info_panel := UiStyle.panel(UiStyle.WHITE, 30)
	_info = UiStyle.label("Kilitli modlara dokunarak neden kapalı olduklarını görebilirsin.", 22, UiStyle.MUTED)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_panel.add_child(_info)
	col.add_child(info_panel)


func _mode_card(m: Dictionary) -> Control:
	var available: bool = bool(m.get("available", false))
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 300)
	var col_bg: Color = Color(str(m.get("color", "#ffffff")))
	UiStyle.style_button(b, col_bg if available else col_bg.lerp(Color("e4dfdb"), 0.6), 34, 7)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_top = 14
	col.offset_bottom = -14
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(str(m.get("icon", "")))
	ic.custom_minimum_size = Vector2(0, 104)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not available:
		ic.modulate = Color(1, 1, 1, 0.45)
	col.add_child(ic)
	var t := UiStyle.label(str(m.get("title", "")), 27)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var d := UiStyle.label(str(m.get("desc", "")), 18, UiStyle.INK if available else UiStyle.MUTED)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(d)
	if not available:
		var lock := TextureRect.new()
		lock.texture = UiStyle.tex("res://assets/ui/icon_lock.svg")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.size = Vector2(64, 64)
		lock.position = Vector2(12, 12)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	var id: String = str(m.get("id", ""))
	b.pressed.connect(func() -> void:
		if available:
			_mode = id
			show_create()
		else:
			_info.text = "%s: %s" % [str(m.get("title", "")), str(m.get("lock_reason", "Henüz hazır değil."))]
			_info.add_theme_color_override("font_color", UiStyle.INK)
			UiStyle.pop(b, 0.05))
	return b


# ------------------------------------------------------------------ 3) karakter oluşturma

func show_create() -> void:
	page = "create"
	_clear()
	_sliders.clear()
	_origin = "biological"
	_start_age = float(_modes_cfg().get("together_start_age", 24)) if _mode == "together" else 0.0
	var mode_def: Dictionary = _mode_def(_mode)
	var col := _page_column(30)
	col.add_child(_header(str(mode_def.get("title", "")), show_modes))
	col.add_child(_preview_box(300, 0.62, _look, _preview_stage()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var card := UiStyle.panel(Color(1, 1, 1, 0.94), 34)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(card)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 18)
	card.add_child(form)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Adı ne olsun?"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 86)
	form.add_child(_name_edit)

	form.add_child(_section_title("Saç modeli"))
	form.add_child(_chips(HAIR_STYLES, str(_look["hair_style"]), func(v: String) -> void:
		_look["hair_style"] = v
		_refresh_preview()))
	form.add_child(_section_title("Saç rengi"))
	form.add_child(_swatches(HAIR, "hair_color"))
	form.add_child(_section_title("Ten rengi"))
	form.add_child(_swatches(SKIN, "skin_color"))
	form.add_child(_section_title("Tişört"))
	var shirt_hex: Array = []
	for sid in START_SHIRTS:
		shirt_hex.append(str(ItemDB.get_def(sid).get("color", "#ffffff")))
	form.add_child(_swatches(shirt_hex, "shirt_hex"))

	form.add_child(_section_title("Başlangıç mizacı"))
	for tr in TRAITS:
		form.add_child(_trait_row(tr))
	var note := UiStyle.label("Bunlar yalnızca başlangıç eğilimidir; karakter zamanla kendi yolunu çizer.", 19, UiStyle.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(note)

	if _mode == "dream_child":
		form.add_child(_section_title("Nasıl gelsin?"))
		form.add_child(_chips([["biological", "Doğum"], ["adopted", "Evlat edinme"]], _origin, func(v: String) -> void:
			_origin = v
			_refresh_preview()))
		var an := UiStyle.label("Evlat edinilen çocuk %d yaşında gelir; sana güvenmesi zaman alır." % int(_modes_cfg().get("adopted_start_age", 5)), 19, UiStyle.MUTED)
		an.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		form.add_child(an)
	if _mode == "timeless":
		form.add_child(_section_title("Başlangıç yaşı"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		form.add_child(row)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 79
		s.step = 1
		s.value = 0
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.custom_minimum_size = Vector2(0, 60)
		row.add_child(s)
		_age_label = UiStyle.label("0 yaş", 28)
		_age_label.custom_minimum_size = Vector2(110, 0)
		row.add_child(_age_label)
		s.value_changed.connect(func(v: float) -> void:
			_start_age = v
			_age_label.text = "%d yaş" % int(v)
			_refresh_preview())

	if _mode == "together":
		form.add_child(_section_title("Başlangıç yaşı"))
		var ages: Array = []
		for a in [20, 24, 30, 40]:
			ages.append([str(a), "%d yaş" % a])
		form.add_child(_chips(ages, str(int(_start_age)), func(v: String) -> void:
			_start_age = float(v)
			_refresh_preview()))
		var tn := UiStyle.label("Mahallende yaşıtların, komşuların var. Tanış, arkadaş ol; ikiniz de isterseniz sevgili olun ve birlikte yaşayın.", 19, UiStyle.MUTED)
		tn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		form.add_child(tn)

	form.add_child(_section_title("Yaşam süresi"))
	var lengths: Array = []
	for d in _modes_cfg().get("life_lengths", [30, 60, 90]):
		lengths.append([str(int(d)), "%d gün" % int(d)])
	form.add_child(_chips(lengths, str(_life_days), func(v: String) -> void: _life_days = int(v)))
	var ln := UiStyle.label("Yaşam süresi bir ölüm tarihi değildir; evrelerin ne kadar süreceğini belirler." + (
		" Bu modda sonradan da değiştirebilirsin." if _mode == "timeless" else " Sonradan değiştirilemez."), 19, UiStyle.MUTED)
	ln.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(ln)

	var start := UiStyle.pill_button("Yaşamı başlat", UiStyle.GREEN, "res://assets/ui/icon_play.svg", 38, 112)
	start.pressed.connect(_on_start)
	col.add_child(start)
	_info = UiStyle.label("", 22, UiStyle.RED)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_info)


func _preview_stage() -> String:
	var age: float = 0.0
	if _mode == "dream_child" and _origin == "adopted":
		age = float(_modes_cfg().get("adopted_start_age", 5))
	elif _mode == "timeless" or _mode == "together":
		age = _start_age
	return LifeClock.stage_for_age(age)


func _refresh_preview() -> void:
	if _preview == null:
		return
	_preview.setup(_look)
	_preview.set_stage(_preview_stage())
	_preview.scale = Vector2.ONE * 0.62 * _preview.stage_scale()
	_preview.react("arrive")


func _section_title(text: String) -> Label:
	return UiStyle.label(text, 28)


func _swatches(colors: Array, key: String) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 14)
	var buttons: Array = []
	for hex in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 76)
		row.add_child(b)
		buttons.append(b)
		var value: String = str(hex)
		b.pressed.connect(func() -> void:
			_look[key] = value
			if key == "shirt_hex":
				for sid in START_SHIRTS:
					if str(ItemDB.get_def(sid).get("color", "")) == value:
						_look["shirt"] = sid
			for other in buttons:
				_style_swatch(other, str(other.get_meta("hex")), str(other.get_meta("hex")) == value)
			_refresh_preview())
		b.set_meta("hex", value)
		var cur: String = str(_look.get(key, ""))
		if key == "shirt_hex":
			cur = str(ItemDB.get_def(str(_look.get("shirt", ""))).get("color", ""))
		_style_swatch(b, value, value == cur)
	return row


func _style_swatch(b: Button, hex: String, selected: bool) -> void:
	UiStyle.style_button(b, Color(hex), 38, 4)
	if selected:
		for s in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(s) as StyleBoxFlat
			sb.border_color = UiStyle.ORANGE
			sb.set_border_width_all(9)


func _trait_row(tr: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(str(tr[3]))
	ic.custom_minimum_size = Vector2(48, 48)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var l := UiStyle.label(str(tr[1]), 21, UiStyle.MUTED)
	l.custom_minimum_size = Vector2(96, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = -1.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = 0.0
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 56)
	row.add_child(s)
	_sliders[str(tr[0])] = s
	var r := UiStyle.label(str(tr[2]), 21, UiStyle.MUTED)
	r.custom_minimum_size = Vector2(96, 0)
	row.add_child(r)
	return row


func _chips(options: Array, current: String, on_pick: Callable) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	var buttons: Array = []
	for opt in options:
		var b := Button.new()
		b.text = str(opt[1])
		b.custom_minimum_size = Vector2(130, 76)
		b.add_theme_font_size_override("font_size", 27)
		var value: String = str(opt[0])
		b.set_meta("value", value)
		UiStyle.style_button(b, UiStyle.ORANGE if value == current else UiStyle.WHITE, 38, 4)
		row.add_child(b)
		buttons.append(b)
		b.pressed.connect(func() -> void:
			for other in buttons:
				UiStyle.style_button(other, UiStyle.ORANGE if str(other.get_meta("value")) == value else UiStyle.WHITE, 38, 4)
			on_pick.call(value))
	return row


func _header(text: String, back: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var b := UiStyle.round_button(UiStyle.tex("res://assets/ui/icon_back.svg"), 84)
	b.pressed.connect(back)
	row.add_child(b)
	var t := UiStyle.title(text, 46)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	return row


func _on_start() -> void:
	var tendencies: Dictionary = {}
	for axis in _sliders.keys():
		tendencies[axis] = (_sliders[axis] as HSlider).value
	var options: Dictionary = {"life_days": _life_days, "origin": _origin}
	if _mode == "dream_child" and _origin == "adopted":
		options["start_age"] = float(_modes_cfg().get("adopted_start_age", 5))
	elif _mode == "timeless" or _mode == "together":
		options["start_age"] = _start_age
	var name_text: String = _name_edit.text.strip_edges()
	if name_text == "":
		_info.text = "Önce bir ad yaz."
		UiStyle.pop(_name_edit, 0.06)
		return
	var look: Dictionary = _look.duplicate()
	look.erase("shirt_hex")
	if GameState.new_game(_slot, name_text, look, tendencies, _mode, options):
		get_tree().change_scene_to_file(HOME)
	else:
		_info.text = "Yeni yaşam başlatılamadı (yuva dolu ya da kayıt yazılamadı)."


func _modes_cfg() -> Dictionary:
	return PConfig.load_json(MODES_PATH)


func _mode_def(id: String) -> Dictionary:
	for m in _modes_cfg().get("modes", []):
		if str(m["id"]) == id:
			return m
	return {}


## Test ve ekran görüntüsü için: belirli bir modun oluşturma ekranını açar.
func open_create(mode_id: String) -> void:
	_mode = mode_id
	show_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match page:
			"create":
				show_modes()
			"modes":
				show_title()
