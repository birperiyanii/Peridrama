class_name ArchivePanel
extends OverlayPanel
## Yaşam Arşivi: sona eren hayatlar. Her biri için biyografi, anma yeri (bahçe ya da müze),
## can dostları, rozetler, günlükten sayfalar ve rüyalar. Salt okunur; hiçbir şey silinmez.

var _body: VBoxContainer
var _entries: Array = []


func _init() -> void:
	title_text = "Yaşam Arşivi"
	title_icon = "res://assets/ui/app_archive.svg"
	card_color = Color("f3ecff")
	card_height_ratio = 0.88


func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	_entries = LifeArchive.list()
	show_list()


func show_list() -> void:
	for ch in _body.get_children():
		ch.queue_free()
	if _entries.is_empty():
		var l := UiStyle.label("Arşiv henüz boş. Bir hayat tamamlandığında burada sonsuza dek saklanır.", 26, UiStyle.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
		return
	for i in _entries.size():
		_body.add_child(_life_card(_entries[i], i))


func _life_card(e: Dictionary, index: int) -> Control:
	var b := Button.new()
	UiStyle.style_button(b, UiStyle.WHITE, 28, 4)
	b.custom_minimum_size = Vector2(0, 150)
	b.pressed.connect(func() -> void: show_entry(index))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(110, 140)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(holder)
	var ch := CartoonCharacter.new()
	ch.interactive = false
	holder.add_child(ch)
	ch.setup(e.get("appearance", {}))
	ch.set_stage("elder" if float(e.get("age", 0.0)) >= 60.0 else LifeClock.stage_for_age(float(e.get("age", 30.0))))
	ch.scale = Vector2(0.27, 0.27)
	holder.resized.connect(func() -> void:
		ch.position = Vector2(holder.size.x / 2.0, holder.size.y) - ch.pivot_offset)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	info.add_child(UiStyle.label(str(e.get("name", "")), 32))
	var born: Dictionary = LifeClock.local_datetime(float(e.get("born", 0.0)))
	var ended: Dictionary = LifeClock.local_datetime(float(e.get("ended", 0.0)))
	info.add_child(UiStyle.label("%d yaş · %02d.%02d.%d – %02d.%02d.%d" % [int(e.get("age", 0)),
		int(born["day"]), int(born["month"]), int(born["year"]), int(ended["day"]), int(ended["month"]), int(ended["year"])], 20, UiStyle.MUTED))
	var place := TextureRect.new()
	place.texture = UiStyle.tex("res://assets/ui/grave.svg" if str(e.get("choice", "")) == "grave" else "res://assets/ui/museum.svg")
	place.custom_minimum_size = Vector2(64, 64)
	place.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(place)
	return b


func show_entry(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	var e: Dictionary = _entries[index]
	for ch in _body.get_children():
		ch.queue_free()
	var back := UiStyle.pill_button("Tüm hayatlar", UiStyle.WHITE, "res://assets/ui/icon_back.svg", 22, 64)
	back.pressed.connect(show_list)
	_body.add_child(back)
	_body.add_child(UiStyle.label(str(e.get("name", "")), 40))
	for p in e.get("biography", []):
		var l := UiStyle.label(str(p), 23)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
	var ach: Array = e.get("achievements", [])
	if not ach.is_empty():
		_body.add_child(UiStyle.label("Rozetleri", 28, Color("6b4fb8")))
		var al := UiStyle.label(", ".join(ach), 21, UiStyle.MUTED)
		al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(al)
	var pages: Array = e.get("journal", [])
	if not pages.is_empty():
		_body.add_child(UiStyle.label("Günlüğünden", 28, Color("c0505f")))
		for i in range(pages.size() - 1, maxi(-1, pages.size() - 5), -1):
			var pg := UiStyle.panel(Color("fffdf6"), 20)
			var pl := UiStyle.label(str(pages[i].get("text", "")), 21)
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pg.add_child(pl)
			_body.add_child(pg)
	var dreams: Array = e.get("dreams", [])
	if not dreams.is_empty():
		_body.add_child(UiStyle.label("Rüyalarından", 28, Color("4f6bb8")))
		for i in range(dreams.size() - 1, maxi(-1, dreams.size() - 3), -1):
			var dl := UiStyle.label("“%s”" % str(dreams[i].get("text", "")), 21, UiStyle.MUTED)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(dl)
