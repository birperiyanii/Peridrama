class_name InventoryPanel
extends OverlayPanel
## Envanter: yiyecekler (adetleriyle) ve dekorasyon (odaya koy / kaldır).

signal decor_changed
signal open_shop(shop_id: String)

var current_room: String = "living"
var _tab: String = "food"
var _tabs: HBoxContainer
var _list: VBoxContainer
var _status: Label


func _init(p_room: String = "living") -> void:
	current_room = p_room
	title_text = "Envanter"
	title_icon = "res://assets/ui/btn_inventory.svg"
	card_color = Color("fff7dc")


func _build() -> void:
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 10)
	content.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_status = UiStyle.label("", 23, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_status)
	_refresh()


func _refresh() -> void:
	for ch in _tabs.get_children():
		ch.queue_free()
	for t in [["food", "Yiyecek"], ["decor", "Dekorasyon"]]:
		var id: String = str(t[0])
		var b := UiStyle.pill_button(str(t[1]), UiStyle.YELLOW if id == _tab else UiStyle.WHITE, "", 26, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_tab = id
			_refresh())
		_tabs.add_child(b)
	for ch in _list.get_children():
		ch.queue_free()
	var c: CharacterData = GameState.character
	var any: bool = false
	for id in ItemDB.in_category(_tab):
		if Inventory.count(c, id) <= 0:
			continue
		any = true
		_list.add_child(_row(str(id)))
	if not any:
		var empty := UiStyle.label("Burada henüz bir şey yok.", 26)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	var shop_btn := UiStyle.pill_button("Mağazaya git", UiStyle.GREEN, "res://assets/ui/app_market.svg", 26, 76)
	shop_btn.pressed.connect(func() -> void:
		open_shop.emit("market" if _tab == "food" else "furniture")
		close())
	_list.add_child(shop_btn)


func _row(id: String) -> Control:
	var c: CharacterData = GameState.character
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 24, 4, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var pic := TextureRect.new()
	pic.texture = UiStyle.tex(ItemDB.icon_of(id))
	pic.custom_minimum_size = Vector2(70, 70)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiStyle.label(ItemDB.name_of(id), 26))
	if _tab == "food":
		col.add_child(UiStyle.label("%d adet · mutfakta sürükleyip ver" % Inventory.count(c, id), 19, UiStyle.MUTED))
	else:
		var room: String = Inventory.decor_room(c, id)
		col.add_child(UiStyle.label(("Şu an: " + str(RoomActivity.room(room).get("label", ""))) if room != "" else "Kutuda", 19, UiStyle.MUTED))
		var b := UiStyle.pill_button("Kaldır" if room != "" else "Bu odaya koy", UiStyle.PINK if room != "" else UiStyle.GREEN, "", 22, 60)
		b.pressed.connect(func() -> void: _toggle_decor(id, room))
		row.add_child(b)
	return p


func _toggle_decor(id: String, room: String) -> void:
	var c: CharacterData = GameState.character
	if room != "":
		Inventory.remove_decor(c, id)
		_status.text = "%s kutuya kaldırıldı." % ItemDB.name_of(id)
	else:
		var slot: String = Inventory.place_decor(c, id, current_room)
		if slot == "":
			_status.text = "Bu odada %s için boş yer yok." % ("duvarda" if str(ItemDB.get_def(id).get("place", "")) == "wall" else "yerde")
		else:
			_status.text = "%s %s yerleştirildi." % [ItemDB.name_of(id), str(RoomActivity.room(current_room).get("label_loc", "")).to_lower()]
	GameState.save_now()
	decor_changed.emit()
	_refresh()
