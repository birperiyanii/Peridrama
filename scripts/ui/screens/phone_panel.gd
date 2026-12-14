class_name PhonePanel
extends OverlayPanel
## Telefon: uygulamalar. Okul ve iş de ileride buradan açılacak (alt gezinmeye eklenmez).

signal open_app(app: String)


func _init() -> void:
	title_text = "Telefon"
	title_icon = "res://assets/ui/btn_phone.svg"
	card_color = Color("3b4256")
	card_height_ratio = 0.84


func _build() -> void:
	var screen := PanelContainer.new()
	var sb := UiStyle.box(Color("dff5ff"), 30, 5, 0)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	screen.add_theme_stylebox_override("panel", sb)
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(screen)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	screen.add_child(col)
	var w: Dictionary = GameState.weather
	var clock := UiStyle.label("%s · %s %d°" % [_time_text(), str(w.get("label", "")), int(w.get("temp", 0))], 26)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(clock)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	col.add_child(grid)
	for app in [
		["market", "Market", "res://assets/ui/app_market.svg"],
		["furniture", "Mobilyacı", "res://assets/ui/app_furniture.svg"],
		["clothes", "Giyim", "res://assets/ui/app_clothes.svg"],
		["wallet", "Cüzdan", "res://assets/ui/app_wallet.svg"],
		["calendar", "Takvim", "res://assets/ui/app_calendar.svg"],
		["wardrobe", "Gardırop", "res://assets/ui/btn_wardrobe.svg"],
		["contacts", "Rehber", "res://assets/ui/app_contacts.svg"],
		["messages", "Mesajlar%s" % (" (%d)" % Social.unread(GameState.character) if Social.unread(GameState.character) > 0 else ""), "res://assets/ui/app_messages.svg"],
		["doctor", "Doktor", "res://assets/ui/app_doctor.svg"],
		["pharmacy", "Eczane", "res://assets/ui/app_pharmacy.svg"],
		["shelter", "Barınak", "res://assets/ui/app_shelter.svg"],
		["games", "Oyunlar", "res://assets/ui/app_games.svg"],
		["achievements", "Rozetler", "res://assets/ui/app_trophy.svg"],
		["collection", "Koleksiyon", "res://assets/ui/app_collection.svg"],
	]:
		grid.add_child(_app(str(app[0]), str(app[1]), str(app[2])))


func _app(id: String, name: String, icon: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var b := UiStyle.round_button(UiStyle.tex(icon), 96)
	b.pressed.connect(func() -> void:
		open_app.emit(id)
		close())
	col.add_child(b)
	var l := UiStyle.label(name, 19)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return col


func _time_text() -> String:
	var h: float = GameState.display_hour()
	return "%02d:%02d" % [int(h), int((h - floor(h)) * 60.0)]
