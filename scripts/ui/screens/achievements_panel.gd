class_name AchievementsPanel
extends OverlayPanel
## Rozetler (7 kategori, ilerleme çubuğu) ve Koleksiyon defteri (kıyafet, dekor, lezzetler,
## gökyüzü, dostlar). Henüz bulunmayanlar gölge olarak görünür; kaçırılan bir şey yoktur.

var tab: String = "badges"
var _body: VBoxContainer
var _tabs: Dictionary = {}


func _init(p_tab: String = "badges") -> void:
	tab = p_tab
	title_text = "Rozetler ve koleksiyon"
	title_icon = "res://assets/ui/app_trophy.svg"
	card_color = Color("fff7dc")
	card_height_ratio = 0.88


func _build() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	for t in [["badges", "Rozetler"], ["collection", "Koleksiyon"]]:
		var b := UiStyle.pill_button(str(t[1]), UiStyle.WHITE, "", 26, 66)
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
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	show_tab(tab)


func show_tab(id: String) -> void:
	tab = id
	for k in _tabs.keys():
		UiStyle.style_button(_tabs[k], UiStyle.YELLOW if k == id else UiStyle.WHITE, 33, 4)
	for ch in _body.get_children():
		ch.queue_free()
	if id == "badges":
		_build_badges()
	else:
		_build_collection()


func _build_badges() -> void:
	var c: CharacterData = GameState.character
	var total: int = Achievements.all().size()
	var head := UiStyle.label("%d / %d rozet" % [Achievements.unlocked_count(c), total], 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(head)
	for cat in Achievements.categories():
		var cid: String = str(cat["id"])
		_body.add_child(UiStyle.label(str(cat["label"]), 28, Color(str(cat.get("color", "#3b2a24"))).darkened(0.35)))
		for a in Achievements.all():
			if str(a.get("cat", "")) == cid:
				_body.add_child(_badge_row(c, a, Color(str(cat.get("color", "#ffd166")))))


func _badge_row(c: CharacterData, a: Dictionary, col: Color) -> Control:
	var done: bool = Achievements.is_unlocked(c, str(a["id"]))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(col.lerp(UiStyle.WHITE, 0.6) if done else UiStyle.WHITE, 26, 4, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var medal := PanelContainer.new()
	medal.add_theme_stylebox_override("panel", UiStyle.box(col if done else UiStyle.TRACK, 36, 4, 0))
	medal.custom_minimum_size = Vector2(72, 72)
	row.add_child(medal)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(str(a.get("icon", "")))
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = Color(1, 1, 1) if done else Color(0, 0, 0, 0.25)
	medal.add_child(ic)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	info.add_child(UiStyle.label(str(a.get("title", "")), 25))
	var d := UiStyle.label(str(a.get("desc", "")), 19, UiStyle.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(d)
	if not done:
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.001
		bar.value = Achievements.progress_of(c, a)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.add_theme_stylebox_override("background", UiStyle.box(UiStyle.TRACK, 7, 2, 0))
		var fill := UiStyle.box(col.darkened(0.1), 7, 2, 0)
		fill.content_margin_left = 0
		fill.content_margin_right = 0
		bar.add_theme_stylebox_override("fill", fill)
		info.add_child(bar)
	var reward := UiStyle.label(("Kazanıldı\n" if done else "") + Wallet.price_text(a.get("reward", {})), 19, Color("3d8a5f") if done else UiStyle.MUTED)
	reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(reward)
	return p


func _build_collection() -> void:
	var c: CharacterData = GameState.character
	for group in Achievements.cfg().get("collections", []):
		var entries: Array = _entries(c, group)
		var have: int = 0
		for e in entries:
			if bool(e["have"]):
				have += 1
		_body.add_child(UiStyle.label("%s  %d/%d" % [str(group.get("label", "")), have, entries.size()], 28))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_body.add_child(grid)
		for e in entries:
			grid.add_child(_tile(e))


## [{id, label, icon, have}]
func _entries(c: CharacterData, group: Dictionary) -> Array:
	var out: Array = []
	match str(group.get("source", "")):
		"items":
			var gid: String = str(group.get("id", ""))
			for cat in group.get("categories", []):
				for id in ItemDB.in_category(str(cat)):
					var have: bool = false
					if gid == "clothes":
						have = c.wardrobe.has(id)
					else:
						have = Progress.collected(c, gid).has(id)
					out.append({"id": id, "label": ItemDB.name_of(id), "icon": ItemDB.icon_of(id), "have": have})
		"list":
			for e in group.get("entries", []):
				out.append({"id": e["id"], "label": e["label"], "icon": e["icon"],
					"have": Progress.collected(c, str(group.get("id", ""))).has(str(e["id"]))})
		"pets":
			for sp in PetSim.species_ids():
				out.append({"id": sp, "label": PetSim.species_label(str(sp)), "icon": "", "species": str(sp),
					"have": Progress.collected(c, "species").has(str(sp))})
	return out


func _tile(e: Dictionary) -> Control:
	var have: bool = bool(e["have"])
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE if have else Color("efe8e2"), 20, 3, 2)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(108, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	if e.has("species"):
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(80, 70)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.clip_contents = true
		holder.modulate = Color(1, 1, 1) if have else Color(0, 0, 0, 0.18)
		col.add_child(holder)
		var pv := PetView.new({"id": "col_" + str(e["species"]), "species": str(e["species"]), "activity": "idle",
			"needs": {"hunger": 80.0, "energy": 80.0, "hygiene": 80.0, "fun": 80.0, "affection": 80.0}})
		pv.interactive = false
		holder.add_child(pv)
		pv.scale = Vector2(0.22, 0.22)
		holder.resized.connect(func() -> void:
			pv.position = Vector2(holder.size.x / 2.0, holder.size.y) - pv.pivot_offset)
	else:
		var ic := TextureRect.new()
		ic.texture = UiStyle.tex(str(e["icon"]))
		ic.custom_minimum_size = Vector2(80, 70)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color(1, 1, 1) if have else Color(0, 0, 0, 0.18)
		col.add_child(ic)
	var l := UiStyle.label(str(e["label"]) if have else "?", 16, UiStyle.INK if have else UiStyle.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(96, 0)
	col.add_child(l)
	return p
