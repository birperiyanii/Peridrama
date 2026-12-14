extends Control
## Ana ekran (Tom/Pou tarzı): tam ekran oda, ortada büyük karakter, üstte ad ve yuvarlak
## ihtiyaç göstergeleri, altta odanın eşyaları ve 5 odalı gezinme çubuğu.
##
## Oyuncu etkiler, karakter karar verir: eşyalar birer ÖNERİDİR, karakter kabul edebilir,
## reddedebilir, erteleyebilir. Karakter bir işle meşgulken kendi odasındadır; boştayken
## oyuncunun açtığı odaya gelir.

const MAIN_MENU := "res://scenes/menus/main_menu.tscn"

var _room: String = "living"
var _view: RoomView = null
var _stage_holder: Control
var _meters: Dictionary = {}
var _name_label: Label
var _stage_label: Label
var _mode_icon: TextureRect
var _bubble: SpeechBubble
var _thought: SpeechBubble
var _activity_icon: TextureRect
var _activity_label: Label
var _actions_row: HBoxContainer
var _nav_row: HBoxContainer
var _nav_buttons: Dictionary = {}
var _away_banner: PanelContainer
var _away_icon: TextureRect
var _away_title: Label
var _away_detail: Label
var _overlay: OverlayPanel = null
var _char_present: bool = true
var _thought_timer: float = 4.0
var _soap_rubs: int = 0


func _ready() -> void:
	if GameState.character == null:
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU)
		return
	theme = UiStyle.theme()
	_build()
	GameState.desire_created.connect(_on_desire_created)
	GameState.journal_added.connect(_on_journal_added)
	var r: String = RoomActivity.room_for(GameState.character.current_activity)
	set_room(r if r != "" else "living", false)
	if not GameState.offline_summary.is_empty():
		var away := AwayPanel.new()
		away.summary = GameState.offline_summary
		GameState.offline_summary = {}
		_open_overlay.call_deferred(away)


# ------------------------------------------------------------------ kurulum

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_holder = Control.new()
	_stage_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage_holder.gui_input.connect(_on_stage_input)
	add_child(_stage_holder)

	# --- üst bölüm
	var top := MarginContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right"]:
		top.add_theme_constant_override("margin_" + side, 16)
	top.add_theme_constant_override("margin_top", 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var top_col := VBoxContainer.new()
	top_col.add_theme_constant_override("separation", 14)
	top_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(top_col)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_col.add_child(bar)
	bar.add_child(_name_pill())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	var journal_btn := UiStyle.round_button(UiStyle.tex("res://assets/ui/btn_journal.svg"), 84)
	journal_btn.pressed.connect(func() -> void: _open_overlay(JournalPanel.new()))
	bar.add_child(journal_btn)
	var album_btn := UiStyle.round_button(UiStyle.tex("res://assets/ui/btn_album.svg"), 84)
	album_btn.pressed.connect(func() -> void: _open_overlay(AlbumPanel.new()))
	bar.add_child(album_btn)
	var settings_btn := UiStyle.round_button(UiStyle.tex("res://assets/ui/btn_menu.svg"), 84)
	settings_btn.pressed.connect(_open_settings)
	bar.add_child(settings_btn)
	var meters := HBoxContainer.new()
	meters.alignment = BoxContainer.ALIGNMENT_CENTER
	meters.add_theme_constant_override("separation", 16)
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_col.add_child(meters)
	for need_id in NeedsSystem.need_ids():
		var m := NeedMeter.new(str(need_id), 90.0)
		meters.add_child(m)
		_meters[need_id] = m

	# --- balonlar (karakterin yanına yerleştirilir)
	_thought = SpeechBubble.new("thought")
	_thought.tail_left = false
	add_child(_thought)
	_bubble = SpeechBubble.new("speech")
	_bubble.tail_left = true
	add_child(_bubble)

	# --- karakter başka odadayken bilgi kartı
	_away_banner = _build_away_banner()
	add_child(_away_banner)

	# --- alt bölüm
	var bottom := MarginContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side in ["left", "right"]:
		bottom.add_theme_constant_override("margin_" + side, 14)
	bottom.add_theme_constant_override("margin_bottom", 14)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	var bottom_col := VBoxContainer.new()
	bottom_col.add_theme_constant_override("separation", 14)
	bottom_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(bottom_col)
	var pill_row := HBoxContainer.new()
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_col.add_child(pill_row)
	pill_row.add_child(_activity_pill())
	_actions_row = HBoxContainer.new()
	_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions_row.add_theme_constant_override("separation", 26)
	_actions_row.custom_minimum_size = Vector2(0, 116)
	_actions_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_col.add_child(_actions_row)
	bottom_col.add_child(_nav_bar())


func _name_pill() -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 40, 5, 5)
	sb.content_margin_left = 14
	sb.content_margin_right = 24
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	_mode_icon = TextureRect.new()
	_mode_icon.custom_minimum_size = Vector2(56, 56)
	_mode_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mode_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mode_icon.texture = UiStyle.tex(str(_mode_info(GameState.character.mode).get("icon", "")))
	row.add_child(_mode_icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	row.add_child(col)
	_name_label = UiStyle.label(GameState.character.display_name, 30)
	col.add_child(_name_label)
	_stage_label = UiStyle.label("", 19, UiStyle.MUTED)
	col.add_child(_stage_label)
	return p


func _activity_pill() -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(Color(1, 1, 1, 0.92), 30, 4, 4)
	sb.content_margin_left = 12
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	_activity_icon = TextureRect.new()
	_activity_icon.custom_minimum_size = Vector2(40, 40)
	_activity_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_activity_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_activity_icon)
	_activity_label = UiStyle.label("", 24)
	_activity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_activity_label)
	return p


func _nav_bar() -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 44, 5, 6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	_nav_row = HBoxContainer.new()
	_nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav_row.add_theme_constant_override("separation", 6)
	p.add_child(_nav_row)
	for r in RoomActivity.rooms():
		var id: String = str(r["id"])
		var b := Button.new()
		b.icon = UiStyle.tex(str(r["icon"]))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 58)
		b.add_theme_constant_override("h_separation", 8)
		b.add_theme_font_size_override("font_size", 24)
		b.custom_minimum_size = Vector2(96, 86)
		b.pressed.connect(func() -> void: set_room(id, true))
		_nav_row.add_child(b)
		_nav_buttons[id] = b
	return p


func _build_away_banner() -> PanelContainer:
	var p := UiStyle.panel(Color("fff3d6"), 34)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.visible = false
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	_away_icon = TextureRect.new()
	_away_icon.custom_minimum_size = Vector2(0, 110)
	_away_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_away_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_away_icon)
	_away_title = UiStyle.label("", 32)
	_away_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_away_title)
	_away_detail = UiStyle.label("", 26, UiStyle.MUTED)
	_away_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_away_detail)
	var go := UiStyle.pill_button("Yanına git", UiStyle.GREEN, "", 30, 84)
	go.pressed.connect(func() -> void:
		var r: String = RoomActivity.room_for(GameState.character.current_activity)
		if r != "":
			set_room(r, true))
	col.add_child(go)
	return p


# ------------------------------------------------------------------ odalar

func set_room(id: String, animate: bool = true) -> void:
	if RoomActivity.room(id).is_empty():
		return
	_room = id
	for rid in _nav_buttons.keys():
		var b: Button = _nav_buttons[rid]
		var selected: bool = rid == id
		var col: Color = Color(str(RoomActivity.room(rid).get("color", "#ffffff")))
		if selected:
			UiStyle.style_button(b, col, 40, 0)
			b.text = str(RoomActivity.room(rid).get("label", ""))
			b.custom_minimum_size = Vector2(200, 86)
		else:
			var flat := StyleBoxFlat.new()
			flat.bg_color = Color(0, 0, 0, 0)
			for s in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(s, flat)
			b.text = ""
			b.custom_minimum_size = Vector2(96, 86)
	_rebuild_view()
	_rebuild_actions()
	_char_present = _is_char_here()
	_view.set_character_present(_char_present, false)
	_update_banner()
	_bubble.hide_now()
	_thought.hide_now()
	if animate:
		UiStyle.pop(_nav_buttons[id], 0.1)
		_stage_holder.modulate.a = 0.4
		create_tween().tween_property(_stage_holder, "modulate:a", 1.0, 0.25)


func current_room() -> String:
	return _room


func _rebuild_view() -> void:
	if _view != null:
		_view.queue_free()
	var c: CharacterData = GameState.character
	_view = RoomViewFactory.create(PSettings.resolved_view_mode(), _room, c.display_name, c.appearance)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_holder.add_child(_view)
	if _view is CartoonRoomView:
		var cv := _view as CartoonRoomView
		cv.set_stage(c.stage(GameState.now()))
		cv.character.tapped.connect(_on_character_tapped)
		cv.character.item_dropped.connect(_on_item_dropped)
		cv.character.item_hover.connect(_on_item_hover)
	_sync_view()


func _rebuild_actions() -> void:
	for child in _actions_row.get_children():
		child.queue_free()
	for a in RoomActivity.room(_room).get("actions", []):
		var b := ItemButton.new(str(a["item"]), str(a["activity"]), str(a.get("mode", "tap")), 112)
		b.item_tapped.connect(_on_item_tapped)
		_actions_row.add_child(b)


func _is_char_here() -> bool:
	var r: String = RoomActivity.room_for(GameState.character.current_activity)
	return r == "" or r == _room


# ------------------------------------------------------------------ her kare

func _process(delta: float) -> void:
	var c: CharacterData = GameState.character
	if c == null or _view == null:
		return
	var now: float = GameState.now()
	for need_id in _meters.keys():
		(_meters[need_id] as NeedMeter).value = float(c.needs.get(need_id, 0.0))
	var stage: String = c.stage(now)
	_stage_label.text = "%s · %d yaş%s" % [LifeClock.stage_label(stage), int(c.age_years(now)),
		" · yaşlanma durdu" if c.aging_paused else ""]
	if _view is CartoonRoomView:
		(_view as CartoonRoomView).set_stage(stage)
	_sync_view()
	var here: bool = _is_char_here()
	if here != _char_present:
		_char_present = here
		_view.set_character_present(here, true)
		_update_banner()
		if here:
			_say(UiStyle.dialogue("arrive"))
		else:
			_bubble.hide_now()
			_thought.hide_now()
	var act: String = c.current_activity
	_activity_label.text = ActivityDB.label(act) if act != "" else "Seni izliyor"
	var prop: String = RoomActivity.prop_for(act)
	_activity_icon.texture = UiStyle.item_tex(prop) if prop != "" else UiStyle.tex(
		"res://assets/ui/need_energy.svg" if RoomActivity.is_sleeping(act) else "res://assets/ui/fx_heart.svg")
	for b in _actions_row.get_children():
		if b is ItemButton:
			(b as ItemButton).modulate.a = 1.0 if _char_present else 0.45
	_thought_timer -= delta
	if _thought_timer <= 0.0:
		_thought_timer = 14.0
		_show_strongest_desire()
	_place_bubbles()


func _sync_view() -> void:
	var c: CharacterData = GameState.character
	_view.set_state(c.current_activity, EmotionSystem.dominant(c), GameState.display_hour())


func _place_bubbles() -> void:
	var rect := Rect2(size.x * 0.25, size.y * 0.38, size.x * 0.5, size.y * 0.4)
	if _view is CartoonRoomView:
		rect = (_view as CartoonRoomView).character_rect()
	var head_y: float = rect.position.y + rect.size.y * 0.08
	if _bubble.visible:
		var x: float = rect.position.x + rect.size.x * 0.62
		_bubble.position = Vector2(clampf(x, 12.0, size.x - _bubble.size.x - 12.0), maxf(250.0, head_y - _bubble.size.y + 10.0))
	if _thought.visible:
		var x2: float = rect.position.x + rect.size.x * 0.38 - _thought.size.x
		_thought.position = Vector2(clampf(x2, 12.0, size.x - _thought.size.x - 12.0), maxf(250.0, head_y - _thought.size.y - 10.0))


func _update_banner() -> void:
	var c: CharacterData = GameState.character
	_away_banner.visible = not _char_present
	if _char_present:
		return
	var r: String = RoomActivity.room_for(c.current_activity)
	var room: Dictionary = RoomActivity.room(r)
	_away_icon.texture = UiStyle.tex(str(room.get("icon", "")))
	_away_title.text = "%s %s" % [c.display_name, str(room.get("label_loc", "")).to_lower()]
	_away_detail.text = ActivityDB.label(c.current_activity)
	_away_banner.reset_size()
	_away_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	UiStyle.pop(_away_banner, 0.06)


# ------------------------------------------------------------------ etkileşimler

func _say(text: String, icon: Texture2D = null, seconds: float = 2.6) -> void:
	if text == "" or not _char_present:
		return
	_bubble.show_text(text, icon, seconds)
	_place_bubbles()


func _show_strongest_desire() -> void:
	var c: CharacterData = GameState.character
	if not _char_present or _overlay != null or RoomActivity.is_sleeping(c.current_activity):
		return
	var best: Dictionary = {}
	for d in DesireSystem.active(c, GameState.now()):
		if best.is_empty() or float(d["strength"]) > float(best["strength"]):
			best = d
	if best.is_empty():
		return
	var act: String = str(best["activity"])
	if act == c.current_activity:
		return
	_thought.show_text(RoomActivity.want_text(act), UiStyle.item_tex(RoomActivity.prop_for(act)), 4.5, 300.0)
	_place_bubbles()


func _on_desire_created(_d: Dictionary) -> void:
	_thought_timer = 0.3


func _on_journal_added(_e: Dictionary) -> void:
	_say("Günlüğüme bir şeyler yazdım.", UiStyle.tex("res://assets/ui/btn_journal.svg"))


func _character() -> CartoonCharacter:
	if _view is CartoonRoomView:
		return (_view as CartoonRoomView).character
	return null


func _react(kind: String) -> void:
	var ch := _character()
	if ch != null:
		ch.react(kind)


func _on_character_tapped() -> void:
	var result: String = GameState.touch()
	_react(result)
	_say(UiStyle.dialogue("touch_" + result))


func _on_stage_input(event: InputEvent) -> void:
	# 2.5D/3D görünümde karaktere dokunmak için sahnenin ortasına dokunulur.
	if _view is CartoonRoomView or not _char_present:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if absf(p.x - size.x / 2.0) < size.x * 0.25 and p.y > size.y * 0.35 and p.y < size.y * 0.8:
			_on_character_tapped()


func _on_item_tapped(item: String, activity: String, mode: String) -> void:
	if not _char_present:
		UiStyle.pop(_away_banner, 0.1)
		return
	if mode == "drag":
		_say(UiStyle.dialogue("rub_hint" if item == "item_soap" else "drag_hint"), UiStyle.item_tex(item))
		return
	suggest(activity, item)


func _on_item_dropped(item: String, activity: String) -> void:
	if activity == "":
		return
	_soap_rubs = 0
	suggest(activity, item)


func _on_item_hover(item: String) -> void:
	var ch := _character()
	if ch == null:
		return
	if item == "item_soap":
		_soap_rubs += 1
		ch.spawn_fx("res://assets/ui/fx_bubble.svg", 2, 120.0)


## Oyuncunun önerisi. Karakter kendi kararını verir; sonuç konuşma balonu ve yüz ifadesiyle görünür.
func suggest(activity: String, item: String = "") -> String:
	var c: CharacterData = GameState.character
	if RoomActivity.is_sleeping(c.current_activity) and activity != c.current_activity:
		_react("sleeping")
		_say(UiStyle.dialogue("touch_sleeping"))
		return "sleeping"
	if c.current_activity == activity:
		_say("Zaten bunu yapıyorum!", UiStyle.item_tex(item))
		return "already"
	var result: String = GameState.suggest(activity)
	_sync_view()
	var ch := _character()
	if result == "accepted":
		if ch != null and item != "":
			ch.prop_override = item
		if ch != null and item == "item_soap":
			ch.spawn_fx("res://assets/ui/fx_bubble.svg", 10, 170.0)
	_react(result)
	_say(UiStyle.dialogue(result), UiStyle.item_tex(item))
	return result


# ------------------------------------------------------------------ pencereler

func _open_overlay(panel: OverlayPanel) -> void:
	if _overlay != null:
		panel.queue_free()
		return
	_overlay = panel
	panel.closed.connect(func() -> void: _overlay = null)
	add_child(panel)


func _open_settings() -> void:
	var s := SettingsPanel.new()
	s.view_mode_changed.connect(func() -> void: set_room(_room, false))
	s.go_main_menu.connect(func() -> void:
		GameState.stop()
		get_tree().change_scene_to_file(MAIN_MENU))
	_open_overlay(s)


func open_panel(kind: String) -> void:
	match kind:
		"journal":
			_open_overlay(JournalPanel.new())
		"album":
			_open_overlay(AlbumPanel.new())
		"settings":
			_open_settings()


func close_overlay() -> void:
	if _overlay != null:
		_overlay.close()


func _mode_info(mode_id: String) -> Dictionary:
	for m in PConfig.load_json("res://data/configurations/modes.json").get("modes", []):
		if str(m["id"]) == mode_id:
			return m
	return {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _overlay != null:
		_overlay.close()
