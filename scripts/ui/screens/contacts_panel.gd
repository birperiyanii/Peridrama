class_name ContactsPanel
extends OverlayPanel
## Rehber: mahalledeki NPC'ler. Her kişinin ilişkisi (rolü), karakterin ona bakışı (sevgi, güven,
## yakınlık, yetişkinlerde romantik çekim) ve şu an nerede olduğu. Etkileşimler birer öneridir:
## önce karakter, sonra karşı taraf karar verir.

var _body: VBoxContainer
var _status: Label


func _init() -> void:
	title_text = "Rehber"
	title_icon = "res://assets/ui/app_contacts.svg"
	card_color = Color("eef7ff")
	card_height_ratio = 0.88


func _build() -> void:
	_status = UiStyle.label("", 22, Color("3d6b8a"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	content.add_child(_status)
	show_list()


func show_list() -> void:
	for ch in _body.get_children():
		ch.queue_free()
	var c: CharacterData = GameState.character
	if c.age_cache < 3.0:
		var l := UiStyle.label("%s henüz çok küçük. Komşular arada bir uğrayıp seviyor." % c.display_name, 24, UiStyle.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
	var list: Array = c.npcs.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: Dictionary = Social.dims(c, a)
		var db: Dictionary = Social.dims(c, b)
		return float(da.get("affection", 0.0)) + float(da.get("closeness", 0.0)) > float(db.get("affection", 0.0)) + float(db.get("closeness", 0.0)))
	for npc in list:
		_body.add_child(_row(c, npc))


func _row(c: CharacterData, npc: Dictionary) -> Control:
	var b := Button.new()
	UiStyle.style_button(b, UiStyle.WHITE, 28, 4)
	b.custom_minimum_size = Vector2(0, 128)
	var id: String = str(npc["id"])
	b.pressed.connect(func() -> void: show_person(id))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -12
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(_face(npc, Social.age_of(c, npc), 104.0))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var role: String = Social.role_of(c, npc)
	info.add_child(UiStyle.label("%s · %d yaş" % [str(npc["name"]), int(Social.age_of(c, npc))], 28))
	var where: String = {"school": "Okulda", "work": "İşte"}.get(Social.busy(c, npc, GameState.now()), "Müsait")
	info.add_child(UiStyle.label("%s · %s" % [Social.role_label(role), where], 21, _role_color(role)))
	info.add_child(_hearts(float(Social.dims(c, npc).get("affection", 0.0))))
	return b


func _face(npc: Dictionary, age: float, s: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(s, s)
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ch := CartoonCharacter.new()
	ch.interactive = false
	holder.add_child(ch)
	ch.setup(npc.get("appearance", {}))
	ch.set_stage(LifeClock.stage_for_age(age))
	ch.set_state("", "happiness")
	var k: float = s / 330.0
	ch.scale = Vector2(k, k)
	# Ölçek ayakların altındaki pivot etrafında; yüzü kutunun ortasına getir.
	holder.resized.connect(func() -> void:
		var top_left: Vector2 = Vector2(holder.size.x / 2.0 - 200.0 * k, holder.size.y * 0.5 - 200.0 * k)
		ch.position = top_left - ch.pivot_offset * (Vector2.ONE - ch.scale))
	return holder


func _hearts(v: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n: int = clampi(int(round(v * 5.0)), 0, 5)
	for i in 5:
		var h := TextureRect.new()
		h.texture = UiStyle.tex("res://assets/ui/fx_heart.svg")
		h.custom_minimum_size = Vector2(24, 24)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.modulate = Color(1, 1, 1, 1.0 if i < n else 0.22)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(h)
	return row


func _role_color(role: String) -> Color:
	return {"partner": Color("d6336c"), "housemate": Color("2f9e44"), "best_friend": Color("1c7ed6"),
		"friend": Color("3d8a5f"), "rival": Color("e8590c")}.get(role, UiStyle.MUTED)


func show_person(id: String) -> void:
	var c: CharacterData = GameState.character
	var npc: Dictionary = Social.find(c, id)
	if npc.is_empty():
		return
	for ch in _body.get_children():
		ch.queue_free()
	var back := UiStyle.pill_button("Rehber", UiStyle.WHITE, "res://assets/ui/icon_back.svg", 22, 60)
	back.pressed.connect(show_list)
	_body.add_child(back)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_body.add_child(top)
	top.add_child(_face(npc, Social.age_of(c, npc), 150.0))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	info.add_child(UiStyle.label(str(npc["name"]), 36))
	var role: String = Social.role_of(c, npc)
	info.add_child(UiStyle.label("%d yaş · %s" % [int(Social.age_of(c, npc)), Social.role_label(role)], 22, _role_color(role)))
	var traits: Array = []
	var p: Dictionary = npc.get("personality", {})
	if float(p.get("extraversion", 0.0)) > 0.3:
		traits.append("sosyal")
	elif float(p.get("extraversion", 0.0)) < -0.3:
		traits.append("sakin")
	if float(p.get("warmth", 0.0)) > 0.3:
		traits.append("sıcakkanlı")
	if float(p.get("curiosity", 0.0)) > 0.3:
		traits.append("meraklı")
	if float(p.get("patience", 0.0)) < -0.3:
		traits.append("sabırsız")
	if not traits.is_empty():
		info.add_child(UiStyle.label(", ".join(traits).capitalize(), 20, UiStyle.MUTED))
	var d: Dictionary = Social.dims(c, npc)
	var dims_list: Array = [["affection", "Sevgi"], ["trust", "Güven"], ["closeness", "Yakınlık"]]
	if Social.romance_ok(c, npc):
		dims_list.append(["romantic_attraction", "Romantik çekim"])
	if float(d.get("resentment", 0.0)) > 0.05:
		dims_list.append(["resentment", "Kırgınlık"])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	for dl in dims_list:
		grid.add_child(UiStyle.label(str(dl[1]), 21, UiStyle.MUTED))
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.value = float(d.get(str(dl[0]), 0.0))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(300, 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UiStyle.box(UiStyle.TRACK, 9, 3, 0))
		var fill := UiStyle.box(Color("e8590c") if str(dl[0]) == "resentment" else Color("ff8fa3"), 9, 3, 0)
		fill.content_margin_left = 0
		fill.content_margin_right = 0
		bar.add_theme_stylebox_override("fill", fill)
		grid.add_child(bar)
	var note := UiStyle.label("Bunlar %s bakışı. %s de kendi duygularıyla karar verir." % [UiStyle.genitive(c.display_name), str(npc["name"])], 19, UiStyle.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(note)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	_body.add_child(flow)
	var icfg: Dictionary = Social.cfg().get("interactions", {})
	for kind in icfg.keys():
		var why: String = Social.blocked_reason(c, npc, str(kind))
		# Gösterilmeyecek teklifler: yaşa, moda ya da duruma uymayanlar (olmayan özellik düğmesi yok).
		if why in ["not_adult", "mode", "role", "already", "has_partner", "has_housemate", "unknown", "too_young"]:
			continue
		var k: String = str(kind)
		var btn := UiStyle.pill_button(str(icfg[kind].get("label", k)), Color("fff3d6") if why == "" else Color("eeeeee"), str(icfg[kind].get("icon", "")), 21, 66)
		btn.disabled = why != ""
		btn.pressed.connect(func() -> void: _do(id, k))
		flow.add_child(btn)
	if Social.blocked_reason(c, npc, "move_in") == "not_close" and c.mode == "together":
		var hint := UiStyle.label("Birlikte yaşamayı teklif etmek için sevgili ya da yakın arkadaş olmalısınız.", 19, UiStyle.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(hint)


func _do(id: String, kind: String) -> void:
	var c: CharacterData = GameState.character
	var npc: Dictionary = Social.find(c, id)
	var res: Dictionary = GameState.social_interact(id, kind)
	var r: String = str(res.get("result", ""))
	var nm: String = str(npc.get("name", ""))
	var line: String = str(res.get("line", ""))
	match r:
		"accepted":
			_status.text = "%s: “%s”" % [nm, line] if line != "" else "%s kabul etti." % nm
			if kind in ["meet", "date", "invite", "call"]:
				close()
				return
		"refused":
			_status.text = "%s şu an istemiyor." % c.display_name
		"postponed":
			_status.text = "%s: “Biraz sonra olur mu?”" % c.display_name
		"undecided":
			_status.text = "%s kararsız kaldı." % c.display_name
		"busy", "declined", "argument":
			_status.text = "%s: “%s”" % [nm, line]
		"blocked":
			_status.text = {"away": "%s şu an evde değil." % c.display_name, "rival": "Önce barışmalısınız.",
				"has_visitor": "Evde zaten bir misafir var."}.get(str(res.get("reason", "")), "Şu an olmaz.")
	UiStyle.pop(_status, 0.08)
	show_person(id)
