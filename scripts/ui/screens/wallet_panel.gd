class_name WalletPanel
extends OverlayPanel
## Cüzdan: oyuncunun Gümüş/Altın/Elmas bakiyesi, dönüştürme ve nasıl kazanılacağı.
## Karakterin kendi birikimi ayrı gösterilir (oyuncu harcayamaz).

var _rows: VBoxContainer
var _status: Label


func _init() -> void:
	title_text = "Cüzdan"
	title_icon = "res://assets/ui/app_wallet.svg"
	card_color = Color("f6ede3")
	card_height_ratio = 0.72


func _build() -> void:
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	content.add_child(_rows)
	_status = UiStyle.label("", 23, UiStyle.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)
	var ex: Dictionary = PConfig.load_json("res://data/configurations/economy.json").get("exchange", {})
	var b1 := UiStyle.pill_button("%d Gümüş → 1 Altın" % int(ex.get("silver_per_gold", 100)), UiStyle.YELLOW, "res://assets/ui/coin_gold.svg", 26, 80)
	b1.pressed.connect(func() -> void: _exchange("silver"))
	content.add_child(b1)
	var b2 := UiStyle.pill_button("%d Altın → 1 Elmas" % int(ex.get("gold_per_diamond", 100)), UiStyle.BLUE, "res://assets/ui/coin_diamond.svg", 26, 80)
	b2.pressed.connect(func() -> void: _exchange("gold"))
	content.add_child(b2)
	var how := UiStyle.label("Nasıl kazanılır: karakterle ilgilen (dokun, öner), günlük hediyeni al, yaşam dönümlerini kutla. Elmas gerçek parayla satılmaz.", 20, UiStyle.MUTED)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(how)
	_refresh()


func _refresh() -> void:
	for ch in _rows.get_children():
		ch.queue_free()
	var c: CharacterData = GameState.character
	for cur in Wallet.CURRENCIES:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 26, 4, 4))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		p.add_child(row)
		var ic := TextureRect.new()
		ic.texture = UiStyle.tex(str(Wallet.ICONS[cur]))
		ic.custom_minimum_size = Vector2(56, 56)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var n := UiStyle.label(str(Wallet.NAMES[cur]), 28)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(UiStyle.label(str(Wallet.balance(c, cur)), 32))
		_rows.add_child(p)
	var own := UiStyle.label("%s kendi birikimi: %d Gümüş (iş ve harçlıkla artar)" % [UiStyle.genitive(c.display_name), c.money], 20, UiStyle.MUTED)
	own.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(own)


func _exchange(from: String) -> void:
	_status.text = "Dönüştürüldü!" if GameState.exchange(from) else "Yeterli bakiye yok."
	_refresh()
