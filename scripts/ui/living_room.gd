extends Control
## Oturma odası ekranı. Tüm kontroller gerçek bir işlev taşır:
##  - Öner: karakter öneriyi kabul/ret/erteleyebilir
##  - Günlük / Anılar: karakterin kendi yazdıkları ve hatırladıkları (salt okunur)
##  - Menü: kaydet, test hızı, görünüm (Otomatik / 2D / 2.5D / 3D), ana menüye dön
## Not: Beş yaşam alanı (mutfak, yatak odası, banyo, bahçe) Aşama 7'de eklenecek;
## bu yüzden alt çubukta henüz sahte oda sekmeleri yoktur.

const SPEEDS: Array[float] = [1.0, 60.0, 600.0]

var _lbl_top: Label
var _lbl_mood: Label
var _lbl_thought: Label
var _lbl_toast: Label
var _bars: Dictionary = {}
var _view: RoomView = null
var _view_holder: Control
var _suggest_menu: PopupMenu
var _main_menu: PopupMenu
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: RichTextLabel
var _speed_index: int = 0
var _toast_timer: float = 0.0


func _ready() -> void:
	if GameState.character == null:
		get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
		return
	_build_ui()
	GameState.journal_added.connect(_on_journal_added)
	if not GameState.offline_summary.is_empty():
		_show_offline_summary.call_deferred()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_theme_constant_override("margin_top", 40)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	_lbl_top = _make_label(26)
	root.add_child(_lbl_top)
	_lbl_mood = _make_label(30)
	root.add_child(_lbl_mood)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	for need_id in NeedsSystem.need_ids():
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := _make_label(22)
		name_label.text = NeedsSystem.label(need_id)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 22)
		box.add_child(name_label)
		box.add_child(bar)
		grid.add_child(box)
		_bars[need_id] = bar

	_view_holder = Control.new()
	_view_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view_holder.custom_minimum_size = Vector2(0, 420)
	_view_holder.clip_contents = true
	root.add_child(_view_holder)
	_rebuild_view()

	_lbl_thought = _make_label(28)
	_lbl_thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_lbl_thought)
	_lbl_toast = _make_label(24)
	_lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast.modulate = Color(1, 1, 1, 0)
	root.add_child(_lbl_toast)

	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	root.add_child(bar_row)
	bar_row.add_child(_make_button("Öner", _on_suggest_pressed))
	bar_row.add_child(_make_button("Günlük", _on_journal_pressed))
	bar_row.add_child(_make_button("Anılar", _on_memories_pressed))
	bar_row.add_child(_make_button("Menü", _on_menu_pressed))

	_suggest_menu = _make_popup()
	var suggestable: Array = ActivityDB.suggestable()
	for i in suggestable.size():
		_suggest_menu.add_item(str(ActivityDB.get_def(suggestable[i]).get("suggest_label", suggestable[i])), i)
		_suggest_menu.set_item_metadata(i, suggestable[i])
	_suggest_menu.id_pressed.connect(_on_suggest_chosen)
	add_child(_suggest_menu)

	_main_menu = _make_popup()
	_main_menu.add_item("Kaydet", 0)
	_main_menu.add_item("Test hızı: x1", 1)
	_main_menu.add_item(_view_menu_text(), 2)
	_main_menu.add_item("Ana menüye dön", 3)
	_main_menu.id_pressed.connect(_on_main_menu_chosen)
	add_child(_main_menu)

	_build_panel()


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	_panel.add_child(inner)
	_panel_title = _make_label(34)
	inner.add_child(_panel_title)
	_panel_body = RichTextLabel.new()
	_panel_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_body.add_theme_font_size_override("normal_font_size", 26)
	_panel_body.bbcode_enabled = false
	inner.add_child(_panel_body)
	inner.add_child(_make_button("Kapat", func() -> void: _panel.visible = false))
	add_child(_panel)


func _process(delta: float) -> void:
	var c: CharacterData = GameState.character
	if c == null:
		return
	var now: float = Time.get_unix_time_from_system()
	var dt: Dictionary = LifeClock.local_datetime(now)
	_lbl_top.text = "%02d:%02d  •  %02d.%02d.%d  •  %s  •  %s, %d yaşında" % [
		int(dt["hour"]), int(dt["minute"]), int(dt["day"]), int(dt["month"]), int(dt["year"]),
		LifeClock.season_label(now), LifeClock.stage_label(c.stage(now)), int(c.age_years(now)),
	]
	var dom: String = EmotionSystem.dominant(c)
	_lbl_mood.text = "%s kendini %s hissediyor" % [c.display_name, EmotionSystem.label(dom)]
	for need_id in _bars.keys():
		(_bars[need_id] as ProgressBar).value = float(c.needs.get(need_id, 0.0))
	var act_label: String = ActivityDB.label(c.current_activity) if c.current_activity != "" else "Ne yapacağını düşünüyor"
	_lbl_thought.text = act_label
	if _view != null:
		_view.set_state(c.current_activity, dom, LifeClock.local_hour(now))
	if _toast_timer > 0.0:
		_toast_timer -= delta
		_lbl_toast.modulate.a = clampf(_toast_timer / 1.0, 0.0, 1.0)


# ------------------------------------------------------------------ etkileşimler

func _on_suggest_pressed() -> void:
	_suggest_menu.popup_centered(Vector2i(560, 640))


func _on_suggest_chosen(index: int) -> void:
	var activity_id: String = str(_suggest_menu.get_item_metadata(index))
	var result: String = GameState.suggest(activity_id)
	var name_text: String = GameState.character.display_name
	var messages: Dictionary = {
		"accepted": "%s öneriyi kabul etti.",
		"refused": "%s şu an istemedi.",
		"postponed": "%s bunu sonraya bıraktı.",
		"undecided": "%s karar veremedi.",
	}
	_show_toast(str(messages.get(result, "%s")) % name_text)


func _on_journal_pressed() -> void:
	var c: CharacterData = GameState.character
	var text: String = ""
	var i: int = c.journal.size() - 1
	while i >= 0:
		var e: Dictionary = c.journal[i]
		text += "%s\n%s\n\n" % [str(e.get("date", "")), str(e.get("text", ""))]
		i -= 1
	if text == "":
		text = "%s henüz günlüğe bir şey yazmadı. Gün sonunda ya da sen yokken yazacak." % c.display_name
	_open_panel("Günlük: %s (salt okunur)" % c.display_name, text)


func _on_memories_pressed() -> void:
	var c: CharacterData = GameState.character
	var shown: Array = c.memories.duplicate()
	shown.sort_custom(_newest_first)
	var text: String = ""
	var count: int = 0
	for m in shown:
		if count >= 25:
			break
		var dt: Dictionary = LifeClock.local_datetime(float(m["t"]))
		var what: String = ActivityDB.label(str(m["activity"])) if str(m["activity"]) != "" else str(m["type"])
		var mark: String = "+" if float(m["valence"]) > 0.1 else ("-" if float(m["valence"]) < -0.1 else "·")
		text += "%02d.%02d %02d:%02d  %s  %s\n" % [int(dt["day"]), int(dt["month"]), int(dt["hour"]), int(dt["minute"]), mark, what]
		count += 1
	if text == "":
		text = "Henüz anı yok."
	_open_panel("Anılar", text)


static func _newest_first(a: Dictionary, b: Dictionary) -> bool:
	return float(a["t"]) > float(b["t"])


func _on_menu_pressed() -> void:
	_main_menu.popup_centered(Vector2i(560, 440))


func _on_main_menu_chosen(id: int) -> void:
	match id:
		0:
			var ok: bool = GameState.save_now()
			_show_toast("Kaydedildi." if ok else "Kayıt başarısız oldu!")
		1:
			_speed_index = (_speed_index + 1) % SPEEDS.size()
			GameState.set_time_scale(SPEEDS[_speed_index])
			_main_menu.set_item_text(1, "Test hızı: x%d" % int(SPEEDS[_speed_index]))
			_show_toast("Test hızı x%d (yalnızca ihtiyaç/aktivite hızı)" % int(SPEEDS[_speed_index]))
		2:
			_cycle_view_mode()
		3:
			GameState.stop()
			get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


# ------------------------------------------------------------------ görünüm modu

func _rebuild_view() -> void:
	if _view != null:
		_view.queue_free()
		_view = null
	var c: CharacterData = GameState.character
	var look: Dictionary = c.appearance
	_view = RoomViewFactory.create(
		PSettings.resolved_view_mode(),
		c.display_name,
		Color(str(look.get("skin_color", "#f1c7a5"))),
		Color(str(look.get("hair_color", "#3b2a20"))))
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view_holder.add_child(_view)


func _view_menu_text() -> String:
	var setting: String = PSettings.view_mode_setting()
	var text: String = "Görünüm: " + PSettings.view_label(setting)
	if setting == "auto":
		text += " (%s)" % PSettings.view_label(PSettings.resolved_view_mode())
	return text


func _cycle_view_mode() -> void:
	var next: String = PSettings.next_view_mode(PSettings.view_mode_setting())
	var saved: bool = PSettings.set_view_mode_setting(next)
	_rebuild_view()
	_main_menu.set_item_text(2, _view_menu_text())
	_show_toast(_view_menu_text() if saved else _view_menu_text() + " (ayar kaydedilemedi)")


func _on_journal_added(_e: Dictionary) -> void:
	_show_toast("%s günlüğe bir şeyler yazdı." % GameState.character.display_name)


func _show_offline_summary() -> void:
	var s: Dictionary = GameState.offline_summary
	var names: PackedStringArray = PackedStringArray()
	for id in s.get("top_activities", []):
		names.append(ActivityDB.label(str(id)).to_lower())
	var dialog := AcceptDialog.new()
	dialog.title = "Sen yokken"
	dialog.dialog_text = "%s yaklaşık %.1f saat boyunca kendi hayatını sürdürdü.\nEn çok: %s.\nŞu an kendini %s hissediyor." % [
		GameState.character.display_name, float(s["hours"]), ", ".join(names), EmotionSystem.label(str(s["dominant_emotion"])),
	]
	add_child(dialog)
	dialog.popup_centered(Vector2i(600, 360))


# ------------------------------------------------------------------ yardımcılar

func _open_panel(title: String, body: String) -> void:
	_panel_title.text = title
	_panel_body.text = body
	_panel.visible = true


func _show_toast(text: String) -> void:
	_lbl_toast.text = text
	_toast_timer = 3.0
	_lbl_toast.modulate.a = 1.0


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _make_button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 96)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(handler)
	return b


func _make_popup() -> PopupMenu:
	var p := PopupMenu.new()
	p.add_theme_font_size_override("font_size", 32)
	p.add_theme_constant_override("v_separation", 24)
	return p
