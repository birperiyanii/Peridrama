class_name PetPanel
extends OverlayPanel
## Evcil hayvanlar: her hayvanın kartı (görünüş, ihtiyaçlar, bağ, kişilik, bakım düğmeleri),
## bahçedeki sokak hayvanı ve barınağa geçiş. Bakım düğmeleri birer istektir; hayvan yorgunsa,
## tokken ya da canı istemiyorsa reddedebilir.

signal open_app(app: String)

const CARE: Dictionary = {
	"feed": ["Besle", "res://assets/items/pet_kibble.svg"],
	"play": ["Oyna", "res://assets/items/item_ball.svg"],
	"pet": ["Sev", "res://assets/ui/fx_heart.svg"],
	"brush": ["Tara", "res://assets/items/item_brush.svg"],
	"wash": ["Yıka", "res://assets/items/item_sponge.svg"],
	"clean": ["Temizle", "res://assets/items/item_sponge.svg"],
}

var _list: VBoxContainer
var _status: Dictionary = {}     # pet id → Label
var _bars: Dictionary = {}       # pet id → {need: ProgressBar}
var _views: Dictionary = {}      # pet id → PetView
var _stray_name: LineEdit


func _init() -> void:
	title_text = "Evcil hayvanlar"
	title_icon = "res://assets/ui/btn_pets.svg"
	card_color = Color("fff1e0")
	card_height_ratio = 0.86


func _build() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 16)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var c: CharacterData = GameState.character
	if PetSim.has_stray(c):
		_list.add_child(_stray_card(c))
	if c.pets.is_empty():
		var empty := UiStyle.label("Henüz bir evcil hayvanın yok.\nBarınakta seni bekleyen dostlar var.", 28)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(empty)
	for p in c.pets:
		_list.add_child(_pet_card(p))
	if PetSim.can_adopt(c):
		var b := UiStyle.pill_button("Barınağa git", UiStyle.YELLOW, "res://assets/ui/app_shelter.svg", 30, 88)
		b.pressed.connect(func() -> void:
			open_app.emit("shelter")
			close())
		content.add_child(b)
	else:
		var full := UiStyle.label("En fazla %d evcil hayvan bakabilirsin." % PetSim.max_pets(), 22, UiStyle.MUTED)
		full.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(full)


func _process(_delta: float) -> void:
	var c: CharacterData = GameState.character
	if c == null:
		return
	for p in c.pets:
		var id: String = str(p["id"])
		if not _bars.has(id):
			continue
		for n in PetSim.NEED_IDS:
			(_bars[id][n] as ProgressBar).value = float(p["needs"].get(n, 0.0))
		var lbl: Label = _bars[id].get("activity")
		if lbl != null:
			lbl.text = PetSim.activity_label(str(p.get("activity", "idle")))


func _pet_card(p: Dictionary) -> Control:
	var id: String = str(p["id"])
	var now: float = GameState.now()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 30, 4, 4))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	# görünüş
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(170, 180)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	top.add_child(holder)
	var pv := PetView.new(p)
	pv.interactive = false
	holder.add_child(pv)
	_views[id] = pv
	var k: float = 0.5 if PetSim.habitat(p) != "floor" else 0.56
	pv.scale = Vector2(k, k)
	holder.resized.connect(func() -> void:
		pv.position = Vector2(holder.size.x / 2.0, holder.size.y) - pv.pivot_offset)
	# bilgiler
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	info.add_child(UiStyle.label(str(p["name"]), 34))
	var st: Dictionary = PetSim.stage(p, now)
	info.add_child(UiStyle.label("%s · %s" % [PetSim.species_label(str(p["species"])), str(st.get("label", ""))], 22, UiStyle.MUTED))
	var act := UiStyle.label(PetSim.activity_label(str(p.get("activity", "idle"))), 22, Color("3d8a5f"))
	info.add_child(act)
	info.add_child(_bond_row(p))
	var traits := UiStyle.label(_traits_text(p), 20, UiStyle.MUTED)
	traits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(traits)
	# ihtiyaçlar
	var needs_cfg: Dictionary = PetSim.cfg().get("needs", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	var bars: Dictionary = {"activity": act}
	for n in PetSim.NEED_IDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic := TextureRect.new()
		ic.texture = UiStyle.tex(str(needs_cfg.get(n, {}).get("icon", "")))
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.tooltip_text = str(needs_cfg.get(n, {}).get("label", n))
		row.add_child(ic)
		var bar := _bar(float(p["needs"].get(n, 0.0)))
		row.add_child(bar)
		bars[n] = bar
		grid.add_child(row)
	_bars[id] = bars
	# bakım
	var care := HBoxContainer.new()
	care.add_theme_constant_override("separation", 10)
	care.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(care)
	for a in PetSim.actions(p):
		var key: String = str(a)
		if not CARE.has(key):
			continue
		var b := UiStyle.pill_button(str(CARE[key][0]), Color("ffe3b3"), str(CARE[key][1]), 22, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _care(id, key))
		care.add_child(b)
	var status := UiStyle.label(_memory_line(p), 21, UiStyle.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(status)
	_status[id] = status
	return card


func _bar(v: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = v
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(150, 20)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiStyle.box(UiStyle.TRACK, 10, 3, 0))
	var fill := UiStyle.box(UiStyle.GREEN, 10, 3, 0)
	fill.content_margin_left = 0
	fill.content_margin_right = 0
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _bond_row(p: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var closeness: float = float(p.get("bond_player", {}).get("closeness", 0.0))
	var trust: float = float(p.get("bond_player", {}).get("trust", 0.0))
	var hearts: int = clampi(int(round((closeness + trust) * 2.5)), 0, 5)
	for i in 5:
		var h := TextureRect.new()
		h.texture = UiStyle.tex("res://assets/ui/fx_heart.svg")
		h.custom_minimum_size = Vector2(26, 26)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.modulate = Color(1, 1, 1, 1.0 if i < hearts else 0.22)
		row.add_child(h)
	row.add_child(UiStyle.label(" sana bağlılığı", 18, UiStyle.MUTED))
	return row


func _traits_text(p: Dictionary) -> String:
	var tcfg: Dictionary = PetSim.cfg().get("traits", {})
	var pers: Dictionary = p.get("personality", {})
	var keys: Array = pers.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return absf(float(pers[a]) - 0.5) > absf(float(pers[b]) - 0.5))
	var words: Array = []
	for k in keys.slice(0, 2):
		var info: Dictionary = tcfg.get(k, {})
		words.append(str(info.get("label", k)) if float(pers[k]) >= 0.5 else str(info.get("low", k)))
	return ", ".join(words)


func _memory_line(p: Dictionary) -> String:
	var mems: Array = p.get("memories", [])
	if mems.is_empty():
		return ""
	var texts: Dictionary = {
		"adopted": "Barınaktan eve geldi.", "stray_home": "Sokaktan gelip yuvasını buldu.",
		"first_touch": "İlk kez sevilmeye izin verdi.", "first_feed": "Elinden ilk kez mama yedi.",
		"first_play": "Seninle ilk kez oynadı.", "played_with_char": "%s ile oynadı." % GameState.character.display_name,
	}
	return "Son anısı: " + str(texts.get(str(mems.back().get("kind", "")), "")).trim_suffix(".") + "."


func _care(id: String, kind: String) -> void:
	var c: CharacterData = GameState.character
	var p: Dictionary = PetSim.find(c, id)
	if p.is_empty():
		return
	var r: String = ""
	var line: String = ""
	match kind:
		"feed":
			var food: String = ""
			for f in PetSim.species_def(str(p["species"])).get("foods", []):
				if Inventory.count(c, str(f)) > 0:
					food = str(f)
					break
			if food == "":
				line = "Uygun mama kalmamış. Marketten alabilirsin."
				r = "empty"
			else:
				r = GameState.pet_feed(id, food)
				line = PetLines.pet_line(p, "fed_" + r)
		"play":
			r = GameState.pet_play(id)
			line = PetLines.pet_line(p, r)
		"pet":
			r = GameState.pet_touch(id)
			line = PetLines.pet_line(p, r)
		_:
			r = GameState.pet_clean(id, kind)
			line = {"accepted": "Tertemiz oldu!", "refused": "%s banyoyu pek sevmiyor, kaçtı!" % str(p["name"]),
				"sleeping": "Şşş... uyuyor."}.get(r, "")
			if r == "accepted":
				var pv0: PetView = _views.get(id)
				if pv0 != null:
					pv0.react("clean")
	var pv: PetView = _views.get(id)
	if pv != null and kind != "clean" and kind != "brush" and kind != "wash":
		pv.react("happy" if r == "accepted" or r == "happy" else ("shy" if r == "shy" or r == "full" else "annoyed"))
	var st: Label = _status.get(id)
	if st != null:
		st.text = line
		UiStyle.pop(st, 0.08)


func _stray_card(c: CharacterData) -> Control:
	var sp: String = str(c.stray["species"])
	var trust: float = float(c.stray.get("trust", 0.0))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(Color("e7f6ea"), 30, 4, 4))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	var t := UiStyle.label("Bahçede sahipsiz bir %s var" % PetSim.species_label(sp).to_lower(), 28)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiStyle.label("Güveni:", 22, UiStyle.MUTED))
	var bar := _bar(trust * 100.0)
	row.add_child(bar)
	if trust < 0.99:
		var hint := UiStyle.label("Her gün bahçede ona uygun mamayı sürükleyip bırak. Güvendiğinde onu sahiplenebilirsin.", 21, UiStyle.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(hint)
		return card
	if not PetSim.can_adopt(c):
		col.add_child(UiStyle.label("Yeni bir hayvana yer yok.", 22, UiStyle.MUTED))
		return card
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	col.add_child(name_row)
	_stray_name = LineEdit.new()
	_stray_name.placeholder_text = "Adı ne olsun?"
	_stray_name.text = PetSim.suggest_name(GameState.sim.rng, PetSim.taken_names(c))
	_stray_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stray_name.add_theme_font_size_override("font_size", 26)
	_stray_name.max_length = 16
	name_row.add_child(_stray_name)
	var b := UiStyle.pill_button("Sahiplen", UiStyle.GREEN, "res://assets/ui/fx_heart.svg", 26, 72)
	b.pressed.connect(func() -> void:
		var p: Dictionary = GameState.adopt_stray(_stray_name.text)
		if not p.is_empty():
			close())
	name_row.add_child(b)
	return card
