class_name MessagesPanel
extends OverlayPanel
## Mesajlar (NPC'lerin karaktere yazdıkları) ve Mahalle haberleri (NPC'lerin kendi aralarında
## arkadaş olması, tartışması, barışması). NPC'ler oyuncu yokken de yaşar.

signal open_app(app: String)

var _body: VBoxContainer
var _tabs: Dictionary = {}


func _init() -> void:
	title_text = "Mesajlar"
	title_icon = "res://assets/ui/app_messages.svg"
	card_color = Color("eef7ff")
	card_height_ratio = 0.84


func _build() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	for t in [["messages", "Mesajlar"], ["news", "Mahalle"]]:
		var b := UiStyle.pill_button(str(t[1]), UiStyle.WHITE, "", 24, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = str(t[0])
		b.pressed.connect(func() -> void: show_tab(id))
		row.add_child(b)
		_tabs[id] = b
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	var contacts := UiStyle.pill_button("Rehber", Color("d0ebff"), "res://assets/ui/app_contacts.svg", 24, 70)
	contacts.pressed.connect(func() -> void:
		open_app.emit("contacts")
		close())
	content.add_child(contacts)
	show_tab("messages")
	GameState.mark_messages_read()


func show_tab(id: String) -> void:
	for k in _tabs.keys():
		UiStyle.style_button(_tabs[k], Color("a5d8ff") if k == id else UiStyle.WHITE, 31, 4)
	for ch in _body.get_children():
		ch.queue_free()
	var c: CharacterData = GameState.character
	var list: Array = Social.state(c).get(id, []).duplicate()
	list.reverse()
	if list.is_empty():
		var l := UiStyle.label("Henüz mesaj yok." if id == "messages" else "Mahallede bugün sessiz.", 24, UiStyle.MUTED)
		_body.add_child(l)
		return
	for item in list.slice(0, 25):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE if bool(item.get("read", true)) else Color("fff3d6"), 22, 3, 2))
		var col := VBoxContainer.new()
		p.add_child(col)
		var d: Dictionary = LifeClock.local_datetime(float(item.get("t", 0.0)))
		col.add_child(UiStyle.label("%02d.%02d  %02d:%02d" % [int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])], 18, UiStyle.MUTED))
		var t := UiStyle.label(str(item.get("text", "")), 23)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
		_body.add_child(p)
