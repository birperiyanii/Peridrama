class_name WardrobePanel
extends OverlayPanel
## Gardırop: saç modeli, tişört, desen ve aksesuar. Karakter kıyafeti reddedebilir (özellikle bağımsız bir genç).

const HAIR_STYLES := [["short", "Kısa"], ["long", "Uzun"], ["curly", "Kıvırcık"], ["bun", "Topuz"]]

var _preview: CartoonCharacter
var _tab: String = "shirt"
var _list: HFlowContainer
var _tabs: HBoxContainer
var _status: Label


func _init() -> void:
	title_text = "Gardırop"
	title_icon = "res://assets/ui/btn_wardrobe.svg"
	card_color = Color("fff0e8")
	card_height_ratio = 0.86


func _build() -> void:
	var c: CharacterData = GameState.character
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 330)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(holder)
	_preview = CartoonCharacter.new()
	_preview.interactive = false
	holder.add_child(_preview)
	_preview.set_stage(c.stage(GameState.now()))
	_preview.setup(c.appearance)
	_preview.scale = Vector2.ONE * 0.6
	var pv := _preview
	holder.resized.connect(func() -> void: pv.position = Vector2(holder.size.x / 2.0 - 200.0, holder.size.y - 520.0))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	content.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = HFlowContainer.new()
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 12)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_status = UiStyle.label("", 24, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_status)
	_refresh()


func _refresh() -> void:
	var c: CharacterData = GameState.character
	for ch in _tabs.get_children():
		ch.queue_free()
	for t in [["hair", "Saç"], ["shirt", "Tişört"], ["pattern", "Desen"], ["accessory", "Aksesuar"]]:
		var id: String = str(t[0])
		var b := UiStyle.pill_button(str(t[1]), UiStyle.ORANGE if id == _tab else UiStyle.WHITE, "", 23, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_tab = id
			_refresh())
		_tabs.add_child(b)
	for ch in _list.get_children():
		ch.queue_free()
	if _tab == "hair":
		if c.stage(GameState.now()) == "infancy":
			_status.text = "Bebeklerin saçı henüz uzamadı."
		for hs in HAIR_STYLES:
			var style: String = str(hs[0])
			var selected: bool = str(c.appearance.get("hair_style", "short")) == style
			var b := _swatch(UiStyle.tex("res://assets/characters/hair_%s.svg" % style), str(hs[1]), selected, Color(str(c.appearance.get("hair_color", "#4a3123"))))
			b.pressed.connect(func() -> void:
				GameState.set_hair_style(style)
				_after_change("accepted"))
			_list.add_child(b)
		return
	var ids: Array = []
	for id in ItemDB.all().keys():
		if str(ItemDB.get_def(id).get("slot", "")) == _tab:
			ids.append(id)
	ids.sort()
	for id in ids:
		var def: Dictionary = ItemDB.get_def(id)
		var owned: bool = c.wardrobe.has(id)
		var current: bool = str(c.appearance.get(_tab, "")) == id
		var tint: Color = Color(str(def.get("color", "#ffffff")))
		var b := _swatch(UiStyle.tex(ItemDB.icon_of(id)), str(def.get("name", id)) + ("" if owned else "\n" + Wallet.price_text(ItemDB.price(id))), current, tint)
		if not owned:
			b.modulate = Color(1, 1, 1, 0.6)
		var item_id: String = str(id)
		b.pressed.connect(func() -> void: _choose(item_id))
		_list.add_child(b)


func _swatch(icon: Texture2D, text: String, selected: bool, tint: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(186, 160)
	b.icon = icon
	b.expand_icon = true
	b.text = text
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("icon_normal_color", tint)
	b.add_theme_color_override("icon_hover_color", tint)
	b.add_theme_color_override("icon_pressed_color", tint)
	b.add_theme_color_override("icon_focus_color", tint)
	UiStyle.style_button(b, Color("fff3d6") if selected else UiStyle.WHITE, 26, 5)
	if selected:
		for s in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(s) as StyleBoxFlat
			sb.border_color = UiStyle.ORANGE
			sb.set_border_width_all(7)
	return b


func _choose(id: String) -> void:
	var c: CharacterData = GameState.character
	if not c.wardrobe.has(id):
		var r: String = GameState.buy(id)
		if r == "no_money":
			_status.text = "Bunun için %s gerekiyor." % Wallet.price_text(ItemDB.price(id))
			return
		if r != "ok":
			return
		_status.text = "%s alındı." % ItemDB.name_of(id)
	_after_change(GameState.wear(id))


func _after_change(result: String) -> void:
	var c: CharacterData = GameState.character
	if result == "refused":
		_status.text = "%s: \"Bunu giymem!\" Kendi tarzı var." % c.display_name
		_preview.react("refused")
	elif result == "accepted":
		_preview.setup(c.appearance)
		_preview.react("happy")
		if _status.text == "" or _status.text.begins_with(c.display_name):
			_status.text = ""
	_refresh()
