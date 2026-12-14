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
var _wallet_labels: Dictionary = {}
var _weather_icon: TextureRect
var _weather_label: Label
var _toast: Label
var _actions_age: String = ""
var _pet_bubble: SpeechBubble
var _pet_bubble_id: String = ""
var _stray_shown: bool = false
var _game: MiniGameScreen = null
var _health_btn: Button
var _go_btn: Button


func _ready() -> void:
	if GameState.character == null:
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU)
		return
	theme = UiStyle.theme()
	_build()
	GameState.desire_created.connect(_on_desire_created)
	GameState.journal_added.connect(_on_journal_added)
	GameState.wallet_changed.connect(_refresh_wallet)
	GameState.reward_given.connect(_on_reward)
	GameState.stage_changed.connect(_on_stage_changed)
	GameState.achievement_unlocked.connect(_on_achievement)
	GameState.pets_changed.connect(func() -> void: _rebuild_actions())
	GameState.health_changed.connect(_on_health_changed)
	GameState.dream_added.connect(_on_dream)
	GameState.life_phase.connect(_on_life_phase)
	GameState.social_changed.connect(_on_social)
	GameState.pet_passed.connect(func(p: Dictionary) -> void:
		_show_toast("%s huzur içinde aramızdan ayrıldı." % str(p.get("name", ""))))
	var r: String = RoomActivity.room_for(GameState.character.current_activity)
	set_room(r if r != "" else "living", false)
	var c0: CharacterData = GameState.character
	if LifeEnd.has_ended(c0):
		_show_farewell.call_deferred()
		GameState.offline_summary = {}
		return
	if LifeEnd.is_final(c0) and not bool(c0.life_end.get("notice_shown", false)):
		_open_overlay.call_deferred(FinalDaysPanel.new())
		GameState.offline_summary = {}
		return
	if not GameState.offline_summary.is_empty():
		var away := AwayPanel.new()
		away.summary = GameState.offline_summary
		if GameState.offline_summary.has("gift"):
			_show_toast.call_deferred("Günlük hediye: " + Wallet.price_text(GameState.offline_summary["gift"]))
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
	bar.add_child(_weather_chip())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	bar.add_child(_wallet_pill())
	var settings_btn := UiStyle.round_button(UiStyle.tex("res://assets/ui/btn_menu.svg"), 76)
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

	# --- hızlı erişim (sağ kenar): telefon, gardırop, envanter, oyunlar, hayvanlar, günlük, albüm
	var quick := VBoxContainer.new()
	quick.add_theme_constant_override("separation", 10)
	quick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quick.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quick.offset_top = 262
	quick.offset_right = -12
	add_child(quick)
	for q in [
		["phone", "res://assets/ui/btn_phone.svg"],
		["wardrobe", "res://assets/ui/btn_wardrobe.svg"],
		["inventory", "res://assets/ui/btn_inventory.svg"],
		["games", "res://assets/ui/app_games.svg"],
		["pets", "res://assets/ui/btn_pets.svg"],
		["journal", "res://assets/ui/btn_journal.svg"],
		["album", "res://assets/ui/btn_album.svg"],
	]:
		var kind: String = str(q[0])
		var qb := UiStyle.round_button(UiStyle.tex(str(q[1])), 72)
		qb.pressed.connect(func() -> void: open_panel(kind))
		quick.add_child(qb)

	# --- sağlık düğmesi (sol kenar; yalnızca hastayken görünür)
	_health_btn = UiStyle.round_button(UiStyle.tex("res://assets/ui/sick_flu.svg"), 76, Color("ffe1e1"))
	_health_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_health_btn.position = Vector2(14, 262)
	_health_btn.visible = false
	_health_btn.pressed.connect(func() -> void: open_panel("doctor"))
	add_child(_health_btn)

	# --- ödül bildirimi
	_toast = UiStyle.label("", 28, UiStyle.WHITE)
	_toast.add_theme_color_override("font_outline_color", UiStyle.INK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 222
	_toast.offset_bottom = 262
	_toast.modulate.a = 0.0
	add_child(_toast)

	# --- balonlar (karakterin yanına yerleştirilir)
	_thought = SpeechBubble.new("thought")
	_thought.tail_left = false
	add_child(_thought)
	_bubble = SpeechBubble.new("speech")
	_bubble.tail_left = true
	add_child(_bubble)
	_pet_bubble = SpeechBubble.new("speech")
	_pet_bubble.tail_left = true
	add_child(_pet_bubble)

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


func _weather_chip() -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 36, 5, 5)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	_weather_icon = TextureRect.new()
	_weather_icon.custom_minimum_size = Vector2(46, 46)
	_weather_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_weather_icon)
	_weather_label = UiStyle.label("", 20)
	_weather_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_weather_label)
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			open_panel("calendar"))
	return p


func _wallet_pill() -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 36, 5, 5)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	p.add_child(row)
	for cur in Wallet.CURRENCIES:
		var ic := TextureRect.new()
		ic.texture = UiStyle.tex(str(Wallet.ICONS[cur]))
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var l := UiStyle.label("0", 20)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(0, 0)
		row.add_child(l)
		_wallet_labels[cur] = l
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			open_panel("wallet"))
	_refresh_wallet.call_deferred()
	return p


func _refresh_wallet() -> void:
	var c: CharacterData = GameState.character
	if c == null:
		return
	for cur in _wallet_labels.keys():
		(_wallet_labels[cur] as Label).text = str(Wallet.balance(c, cur))


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	move_child(_toast, -1)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _on_reward(amounts: Dictionary, reason: String) -> void:
	if reason == "stage":
		return
	_show_toast("+" + Wallet.price_text(amounts))


func _on_health_changed(ev: Dictionary) -> void:
	var c: CharacterData = GameState.character
	var id: String = str(ev.get("id", ""))
	match str(ev.get("event", "")):
		"start":
			_show_toast("%s: %s" % [c.display_name, HealthSystem.label(id).to_lower()])
			var d: Dictionary = HealthSystem.def(id)
			_say(UiStyle.pick(d.get("lines", [])), UiStyle.tex(str(d.get("icon", ""))), 3.0)
		"recovered":
			_show_toast("%s iyileşti!" % c.display_name)
			_react("happy")
			_say(UiStyle.pick(["Kendimi çok daha iyi hissediyorum!", "Geçti, oh be!", "İyileştim!"]))
		"treated":
			_react("accepted")


func _on_dream(dream: Dictionary) -> void:
	# Uyanınca rüyasını kısaca anlatır (karakter odadaysa).
	var t := get_tree().create_timer(1.5)
	t.timeout.connect(func() -> void:
		if is_inside_tree() and GameState.character != null and _char_present:
			_say(DreamWriter.short_text(dream), UiStyle.tex("res://assets/ui/need_energy.svg"), 4.0))


func _on_life_phase(kind: String) -> void:
	match kind:
		"final_started":
			close_overlay()
			_open_overlay.call_deferred(FinalDaysPanel.new())
		"ended":
			_show_farewell()


func _show_farewell() -> void:
	if get_node_or_null("Farewell") != null:
		return
	close_overlay()
	if _game != null:
		_game.queue_free()
		_game = null
	var f := FarewellScreen.new()
	f.name = "Farewell"
	f.done.connect(func() -> void:
		GameState.stop()
		get_tree().change_scene_to_file(MAIN_MENU))
	add_child(f)


func _on_achievement(a: Dictionary) -> void:
	_show_toast("Yeni rozet: %s!  +%s" % [str(a.get("title", "")), Wallet.price_text(a.get("reward", {}))])
	var ch := _character()
	if ch != null and _char_present:
		ch.spawn_fx("res://assets/ui/fx_heart.svg", 5, 160.0)


func _on_stage_changed(stage: String) -> void:
	_show_toast("Yeni yaşam evresi: %s!  +%s" % [LifeClock.stage_label(stage), Wallet.price_text(Rewards.amounts("new_stage"))])
	var ch := _character()
	if ch != null:
		ch.spawn_fx("res://assets/ui/fx_heart.svg", 8, 180.0)
		ch.react("happy", 2.0)
	_rebuild_actions()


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
	_go_btn = go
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
	GameState.visit_room(id)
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
	_pet_bubble.hide_now()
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
		cv.pet_tapped.connect(_on_pet_tapped)
		cv.companion_tapped.connect(_on_companion_tapped)
		cv.pet_item_dropped.connect(_on_pet_item_dropped)
		_sync_pets()
	_sync_view()


func _rebuild_actions() -> void:
	for child in _actions_row.get_children():
		child.queue_free()
	var c: CharacterData = GameState.character
	_actions_age = c.stage(GameState.now())
	var room: Dictionary = RoomActivity.room(_room)
	if bool(room.get("food_from_inventory", false)):
		var foods: Array = Inventory.foods_for(c)
		for i in mini(foods.size(), 4):
			var id: String = str(foods[i])
			var fb := ItemButton.new(id, str(ItemDB.get_def(id).get("activity", "eat_snack")), "drag", 108)
			fb.set_badge(Inventory.count(c, id))
			fb.item_tapped.connect(_on_item_tapped)
			_actions_row.add_child(fb)
		var shop_b := UiStyle.round_button(UiStyle.tex("res://assets/ui/app_market.svg"), 96, Color("eafaf1"))
		shop_b.pressed.connect(func() -> void: open_panel("shop_market"))
		_actions_row.add_child(shop_b)
		return
	# Bahçede sokak hayvanı varsa ona uygun mamalar sürüklenebilir.
	if _room == "garden" and PetSim.has_stray(c):
		var stray_foods: Array = PetSim.species_def(str(c.stray["species"])).get("foods", [])
		for f in stray_foods:
			if Inventory.count(c, str(f)) > 0:
				var pf := ItemButton.new(str(f), "", "drag", 108)
				pf.set_badge(Inventory.count(c, str(f)))
				pf.item_tapped.connect(func(_i: String, _a: String, _m: String) -> void:
					_pet_say("stray", "Mamayı sürükleyip ona bırak.", UiStyle.item_tex(str(f))))
				_actions_row.add_child(pf)
	for a in room.get("actions", []):
		var act: String = str(a["activity"])
		if not ActivityDB.age_ok(act, c.age_cache):
			continue
		var b := ItemButton.new(str(a["item"]), act, str(a.get("mode", "tap")), 112)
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
		var cv := _view as CartoonRoomView
		cv.set_stage(stage)
		cv.set_weather(str(GameState.weather.get("kind", "sunny")))
		cv.set_rainbow(GameState.rainbow_active())
		cv.character.set_sick(HealthSystem.look(c))
		cv.set_decor(c.decor.get(_room, {}))
		_sync_pets()
		_sync_companion()
		if _overlay == null:
			cv.character.setup(c.appearance)
	if stage != _actions_age:
		_rebuild_actions()
	var sick: bool = HealthSystem.is_sick(c)
	if sick != _health_btn.visible:
		_health_btn.visible = sick
		if sick:
			UiStyle.pop(_health_btn, 0.2)
	if sick:
		_health_btn.scale = Vector2.ONE * (1.0 + 0.05 * sin(Time.get_ticks_msec() / 250.0))
	var w: Dictionary = GameState.weather
	_weather_icon.texture = UiStyle.tex(Weather.icon(str(w.get("kind", "sunny"))))
	var h: float = GameState.display_hour()
	_weather_label.text = "%02d:%02d\n%d° %s" % [int(h), int((h - floor(h)) * 60.0), int(w.get("temp", 0)), str(w.get("season", ""))]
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
	if _room == "garden" and PetSim.has_stray(c) != _stray_shown:
		_stray_shown = PetSim.has_stray(c)
		_rebuild_actions()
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
		_bubble.position = Vector2(clampf(x, 12.0, size.x - _bubble.size.x - 104.0), maxf(250.0, head_y - _bubble.size.y + 10.0))
	if _thought.visible:
		var x2: float = rect.position.x + rect.size.x * 0.38 - _thought.size.x
		_thought.position = Vector2(clampf(x2, 12.0, size.x - _thought.size.x - 104.0), maxf(250.0, head_y - _thought.size.y - 10.0))
	if _pet_bubble.visible and _view is CartoonRoomView:
		var pr: Rect2 = (_view as CartoonRoomView).pet_rect(_pet_bubble_id)
		if pr.size == Vector2.ZERO:
			_pet_bubble.hide_now()
		else:
			_pet_bubble.position = Vector2(
				clampf(pr.position.x + pr.size.x * 0.55, 12.0, size.x - _pet_bubble.size.x - 104.0),
				maxf(250.0, pr.position.y + pr.size.y * 0.1 - _pet_bubble.size.y))


func _update_banner() -> void:
	var c: CharacterData = GameState.character
	_away_banner.visible = not _char_present
	if _char_present:
		return
	var r: String = RoomActivity.room_for(c.current_activity)
	var room: Dictionary = RoomActivity.room(r)
	if RoomActivity.is_outside(c.current_activity):
		# Evin dışında (doktor; ileride okul ve iş): yanına gidilemez, dönmesi beklenir.
		_away_icon.texture = UiStyle.tex(RoomActivity.place_icon(c.current_activity))
		_away_title.text = "%s %s" % [c.display_name, RoomActivity.place_label(c.current_activity).to_lower()]
		_away_detail.text = "Birazdan eve döner."
		_go_btn.visible = false
	else:
		_away_icon.texture = UiStyle.tex(str(room.get("icon", "")))
		_away_title.text = "%s %s" % [c.display_name, str(room.get("label_loc", "")).to_lower()]
		_away_detail.text = ActivityDB.label(c.current_activity)
		_go_btn.visible = true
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
	if HealthSystem.is_sick(c) and randf() < 0.5:
		var info: Array = HealthSystem.summary(c)
		var cond: Dictionary = info[randi() % info.size()]
		_say(UiStyle.pick(cond.get("lines", [])), UiStyle.tex(str(cond.get("icon", ""))), 3.0)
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
	if ItemDB.category(item) == "food":
		offer_food(item)
		return
	suggest(activity, item)


## Mutfakta yiyecek vermek: karakter kabul ederse envanterden bir tane tükenir.
func offer_food(item: String) -> String:
	var c: CharacterData = GameState.character
	if RoomActivity.is_sleeping(c.current_activity):
		_react("sleeping")
		_say(UiStyle.dialogue("touch_sleeping"))
		return "sleeping"
	var result: String = GameState.offer_food(item)
	if result == "empty":
		_say("Buzdolabında hiç kalmamış.", UiStyle.tex("res://assets/ui/app_market.svg"))
		return result
	_sync_view()
	var ch := _character()
	if result == "accepted" and ch != null:
		ch.prop_override = item
	_react(result)
	_say(UiStyle.dialogue(result), UiStyle.item_tex(item))
	_rebuild_actions()
	return result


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


# ------------------------------------------------------------------ evcil hayvanlar

## Bu odadaki hayvanlar: yerdeki hayvanlar kendi odalarında, kafes ve fanus oturma odasında.
func _sync_pets() -> void:
	if not (_view is CartoonRoomView):
		return
	var c: CharacterData = GameState.character
	var here: Array = []
	for p in c.pets:
		var r: String = "living" if PetSim.habitat(p) != "floor" else str(p.get("room", "living"))
		if r == _room:
			here.append(p)
	var stray: String = str(c.stray.get("species", "")) if _room == "garden" else ""
	(_view as CartoonRoomView).set_pets(here, stray)


func _pet_say(pet_id: String, text: String, icon: Texture2D = null) -> void:
	if text == "":
		return
	_pet_bubble_id = pet_id
	_pet_bubble.show_text(text, icon, 2.6, 380.0)
	_place_bubbles()


func _pet_view(pet_id: String) -> PetView:
	if _view is CartoonRoomView:
		return (_view as CartoonRoomView).pet_view(pet_id)
	return null


func _on_pet_tapped(pet_id: String) -> void:
	var c: CharacterData = GameState.character
	if pet_id == "stray":
		var trust: float = float(c.stray.get("trust", 0.0))
		if trust >= 0.99:
			open_panel("pets")
		else:
			var pv0 := _pet_view(pet_id)
			if pv0 != null:
				pv0.react("shy")
			_pet_say(pet_id, "Ürkek bakıyor. Her gün mama bırak, sana güvensin.")
		return
	var pet: Dictionary = PetSim.find(c, pet_id)
	if pet.is_empty():
		return
	var r: String = GameState.pet_touch(pet_id)
	var pv := _pet_view(pet_id)
	if pv != null:
		pv.react(r)
	_pet_say(pet_id, PetLines.pet_line(pet, r))


func _on_pet_item_dropped(pet_id: String, item: String) -> void:
	var c: CharacterData = GameState.character
	if pet_id == "stray":
		var rs: String = GameState.feed_stray(item)
		var msg: String = {
			"fed": "Yavaşça yaklaştı ve mamayı yedi. Sana biraz daha güveniyor.",
			"ready": "Artık sana güveniyor! Hayvanlar ekranından onu sahiplenebilirsin.",
			"already": "Bugün zaten yedi. Yarın yine gel.",
			"wrong_food": "Bunu yemez.", "empty": "Mama kalmamış.",
		}.get(rs, "")
		var pv0 := _pet_view(pet_id)
		if pv0 != null:
			pv0.react("happy" if rs == "fed" or rs == "ready" else "shy")
		_pet_say(pet_id, msg, UiStyle.item_tex(item))
		_rebuild_actions()
		return
	var pet: Dictionary = PetSim.find(c, pet_id)
	if pet.is_empty():
		return
	var r: String = GameState.pet_feed(pet_id, item)
	var pv := _pet_view(pet_id)
	if pv != null:
		pv.react("happy" if r == "accepted" else ("shy" if r == "full" else "annoyed"))
	_pet_say(pet_id, PetLines.pet_line(pet, "fed_" + r), UiStyle.item_tex(item))


# ------------------------------------------------------------------ sosyal hayat

## Misafir (yalnızca oturma odasında) ya da ev arkadaşı (o anki odasında) görünür.
func _sync_companion() -> void:
	var cv := _view as CartoonRoomView
	var c: CharacterData = GameState.character
	var st: Dictionary = Social.state(c)
	var vis_id: String = str(st.get("visitor", {}).get("id", ""))
	var npc: Dictionary = {}
	var act: String = ""
	if vis_id != "" and _room == "living":
		npc = Social.find(c, vis_id)
		act = "relax_sofa"
	elif Social.housemate_room(c) == _room:
		npc = Social.housemate(c)
		act = str(st.get("hm_activity", ""))
	if npc.is_empty():
		cv.set_companion("")
		return
	cv.set_companion(str(npc["id"]), npc.get("appearance", {}), LifeClock.stage_for_age(Social.age_of(c, npc)), act)


func _on_companion_tapped(npc_id: String) -> void:
	_pet_say("companion", GameState.chat_with(npc_id))
	if _view is CartoonRoomView and (_view as CartoonRoomView).companion != null:
		(_view as CartoonRoomView).companion.react("happy")


func _on_social(ev: Dictionary) -> void:
	var c: CharacterData = GameState.character
	if c == null:
		return
	match str(ev.get("event", "")):
		"message":
			var npc: Dictionary = Social.find(c, str(ev.get("npc", "")))
			_show_toast("%s mesaj attı" % str(npc.get("name", "")))
			return
		"news":
			return
	var npc2: Dictionary = ev.get("npc", {})
	var nm: String = str(npc2.get("name", ""))
	if str(ev.get("activity", "")) != "":
		# Karakterin kendi seçtiği buluşma sonuçlandı.
		match str(ev.get("result", "")):
			"accepted":
				_show_toast("%s, %s ile görüştü" % [c.display_name, nm])
			"busy", "declined":
				_say("%s müsait değilmiş..." % nm)
		return
	match str(ev.get("result", "")):
		"accepted":
			_react("happy")
			_say("%s: “%s”" % [nm, str(ev.get("line", ""))], UiStyle.tex("res://assets/ui/fx_heart.svg"), 3.0)
		"argument":
			_react("refused")
			_say(str(ev.get("line", "")))


# ------------------------------------------------------------------ mini oyunlar

## Oyunlar ekranından seçilen oyun. Birlikte oyunlarda karakter önce kabul etmeli.
func start_minigame(game_id: String) -> String:
	var def: Dictionary = MiniGames.game_def(game_id)
	if def.is_empty() or _game != null:
		return ""
	var together: bool = str(def.get("category", "")) == "together"
	if together:
		var r: String = GameState.ask_to_play()
		if r != "accepted":
			close_overlay()
			_react(r)
			var lines: Dictionary = {
				"sleeping": UiStyle.dialogue("touch_sleeping"),
				"tired": "Çok yorgunum, sonra oynayalım mı?",
				"refused": "Şimdi canım oyun istemiyor.",
				"postponed": "Biraz sonra oynayalım, olur mu?",
				"undecided": "Hmm... bilemedim.",
			}
			_say(str(lines.get(r, "")), UiStyle.tex("res://assets/ui/app_games.svg"))
			return r
	close_overlay()
	_game = MiniGameScreen.new(game_id, together)
	_game.closed.connect(func() -> void:
		_game = null
		_refresh_wallet())
	add_child(_game)
	return "accepted"


# ------------------------------------------------------------------ pencereler

func _open_overlay(panel: OverlayPanel) -> void:
	if _overlay != null:
		panel.queue_free()
		return
	_overlay = panel
	panel.closed.connect(func() -> void:
		_overlay = null
		_rebuild_actions()
		_refresh_wallet())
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
		"phone":
			var ph := PhonePanel.new()
			ph.open_app.connect(func(app: String) -> void: _open_app.call_deferred(app))
			_open_overlay(ph)
		"wardrobe":
			_open_overlay(WardrobePanel.new())
		"inventory":
			var inv := InventoryPanel.new(_room)
			inv.open_shop.connect(func(sid: String) -> void: _open_app.call_deferred(sid))
			_open_overlay(inv)
		"wallet":
			_open_overlay(WalletPanel.new())
		"calendar":
			_open_overlay(CalendarPanel.new())
		"shop_market":
			_open_overlay(ShopPanel.new("market"))
		"shop_furniture":
			_open_overlay(ShopPanel.new("furniture"))
		"shop_clothes":
			_open_overlay(ShopPanel.new("clothes"))
		"pets":
			var pp := PetPanel.new()
			pp.open_app.connect(func(app: String) -> void: _open_app.call_deferred(app))
			_open_overlay(pp)
		"shelter":
			_open_overlay(ShelterPanel.new())
		"games":
			var gp := GamesPanel.new()
			gp.play.connect(func(gid: String) -> void: start_minigame.call_deferred(gid))
			_open_overlay(gp)
		"contacts":
			_open_overlay(ContactsPanel.new())
		"messages":
			var mp := MessagesPanel.new()
			mp.open_app.connect(func(app: String) -> void: _open_app.call_deferred(app))
			_open_overlay(mp)
		"doctor":
			var dp := DoctorPanel.new()
			dp.open_app.connect(func(app: String) -> void: _open_app.call_deferred(app))
			_open_overlay(dp)
		"shop_pharmacy":
			_open_overlay(ShopPanel.new("pharmacy"))
		"achievements":
			_open_overlay(AchievementsPanel.new("badges"))
		"collection":
			_open_overlay(AchievementsPanel.new("collection"))


func _open_app(app: String) -> void:
	match app:
		"market", "furniture", "clothes", "pharmacy":
			open_panel("shop_" + app)
		_:
			open_panel(app)


func close_overlay() -> void:
	if _overlay != null:
		_overlay.close()


func _mode_info(mode_id: String) -> Dictionary:
	for m in PConfig.load_json("res://data/configurations/modes.json").get("modes", []):
		if str(m["id"]) == mode_id:
			return m
	return {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _game != null:
			_game.close()
		elif _overlay != null:
			_overlay.close()
