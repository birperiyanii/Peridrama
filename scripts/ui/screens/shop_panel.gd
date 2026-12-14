class_name ShopPanel
extends OverlayPanel
## Mağaza: Market (yiyecek, mama), Mobilyacı (dekor), Giyim (tişört, desen, aksesuar), Eczane (ilaç).
## Fiyatlar oyun içi para birimleriyle; gerçek parayla satın alma yoktur.

var shop_id: String = "market"
var _grid: GridContainer
var _tabs: HBoxContainer
var _wallet_label: Label
var _status: Label


func _init(p_shop: String = "market") -> void:
	shop_id = p_shop
	title_text = "Mağaza"
	title_icon = "res://assets/ui/app_market.svg"
	card_color = Color("eafaf1")
	card_height_ratio = 0.84


func _build() -> void:
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 10)
	content.add_child(_tabs)
	_wallet_label = UiStyle.label("", 24)
	content.add_child(_wallet_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)
	_status = UiStyle.label("", 24, UiStyle.MUTED)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)
	_refresh()


func _refresh() -> void:
	for ch in _tabs.get_children():
		ch.queue_free()
	for sh in PConfig.load_json("res://data/configurations/economy.json").get("shops", []):
		var id: String = str(sh["id"])
		var b := UiStyle.pill_button(str(sh["title"]), Color(str(sh["color"])) if id == shop_id else UiStyle.WHITE, str(sh["icon"]), 20, 68)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			shop_id = id
			_refresh())
		_tabs.add_child(b)
	var c: CharacterData = GameState.character
	_wallet_label.text = "Cüzdan: %d Gümüş · %d Altın · %d Elmas" % [
		Wallet.balance(c, "silver"), Wallet.balance(c, "gold"), Wallet.balance(c, "diamond")]
	for ch in _grid.get_children():
		ch.queue_free()
	var ids: Array = ItemDB.in_shop(shop_id)
	ids.sort()
	for id in ids:
		_grid.add_child(_item_card(str(id)))


func _item_card(id: String) -> Control:
	var c: CharacterData = GameState.character
	var def: Dictionary = ItemDB.get_def(id)
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 24, 5, 5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var pic := TextureRect.new()
	pic.texture = UiStyle.tex(ItemDB.icon_of(id))
	pic.custom_minimum_size = Vector2(0, 96)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if def.has("color"):
		pic.modulate = Color(str(def["color"]))
	col.add_child(pic)
	var n := UiStyle.label(str(def.get("name", id)), 22)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(n)
	var price: Dictionary = def.get("price", {})
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	for cur in Wallet.CURRENCIES:
		if int(price.get(cur, 0)) > 0:
			var ic := TextureRect.new()
			ic.texture = UiStyle.tex(str(Wallet.ICONS[cur]))
			ic.custom_minimum_size = Vector2(30, 30)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)
			row.add_child(UiStyle.label(str(int(price[cur])), 22))
	var cat: String = str(def.get("category", ""))
	var owned: bool = ((cat == "clothing" or cat == "accessory") and c.wardrobe.has(id)) or (cat == "decor" and Inventory.count(c, id) > 0)
	var have: int = Inventory.count(c, id)
	var counted: bool = cat == "food" or cat == "pet_food" or cat == "medicine"
	var label: String = "Sende var" if owned else ("Al" + (" (%d)" % have if counted and have > 0 else ""))
	var b := UiStyle.pill_button(label, UiStyle.GREEN if not owned else Color("e4dfdb"), "", 24, 64)
	b.disabled = owned
	b.pressed.connect(func() -> void: _buy(id, b))
	col.add_child(b)
	return p


func _buy(id: String, button: Button) -> void:
	var r: String = GameState.buy(id)
	match r:
		"ok":
			_status.text = "%s alındı!" % ItemDB.name_of(id)
			UiStyle.pop(button, 0.12)
			_refresh()
		"no_money":
			_status.text = "Yeterli paran yok. Karakterle vakit geçirerek, önerilerle ve günlük hediyeyle para kazanabilirsin."
		"owned":
			_status.text = "Bu zaten sende var."
		_:
			_status.text = "Bu eşya bulunamadı."
