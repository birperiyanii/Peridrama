class_name ShelterPanel
extends OverlayPanel
## Barınak: altı tür (kedi, köpek, tavşan, kuş, balık, kaplumbağa). Her hayvanın türüne göre
## kişiliği farklıdır; aynı türden iki hayvan bile birbirine benzemez. Sahiplenmek ücretsizdir.

var _grid: GridContainer
var _picked: String = ""
var _name: LineEdit
var _adopt: Button
var _info: Label
var _cards: Dictionary = {}


func _init() -> void:
	title_text = "Barınak"
	title_icon = "res://assets/ui/app_shelter.svg"
	card_color = Color("fff6e0")
	card_height_ratio = 0.88


func _build() -> void:
	var c: CharacterData = GameState.character
	var intro := UiStyle.label("Bir dost seç ve ona bir ad ver. Hayvanlar kendi kararlarını verir: uyur, oynar, peşinden gelir.", 22, UiStyle.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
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
	for sp in PetSim.species_ids():
		_grid.add_child(_species_card(str(sp)))
	_info = UiStyle.label("", 22)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	_name = LineEdit.new()
	_name.placeholder_text = "Adı ne olsun?"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override("font_size", 28)
	_name.max_length = 16
	_name.text = PetSim.suggest_name(GameState.sim.rng, PetSim.taken_names(c))
	row.add_child(_name)
	_adopt = UiStyle.pill_button("Sahiplen", UiStyle.GREEN, "res://assets/ui/fx_heart.svg", 28, 80)
	_adopt.pressed.connect(_on_adopt)
	row.add_child(_adopt)
	if not PetSim.can_adopt(c):
		_adopt.disabled = true
		_info.text = "En fazla %d evcil hayvan bakabilirsin." % PetSim.max_pets()
	else:
		pick(str(PetSim.species_ids()[0]))


func _species_card(sp: String) -> Control:
	var def: Dictionary = PetSim.species_def(sp)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 250)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_button(b, UiStyle.WHITE, 28, 4)
	b.pressed.connect(func() -> void: pick(sp))
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	b.add_child(holder)
	var pv := PetView.new({"id": "shelter_" + sp, "species": sp, "activity": "idle",
		"needs": {"hunger": 80.0, "energy": 80.0, "hygiene": 80.0, "fun": 80.0, "affection": 80.0}})
	pv.interactive = false
	holder.add_child(pv)
	var k: float = 0.5 if str(def.get("habitat", "floor")) != "floor" else 0.56
	pv.scale = Vector2(k, k)
	var lbl := UiStyle.label(str(def.get("label", sp)), 28)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(lbl)
	holder.resized.connect(func() -> void:
		pv.position = Vector2(holder.size.x / 2.0, holder.size.y - 44.0) - pv.pivot_offset
		lbl.position = Vector2(0, holder.size.y - 44.0)
		lbl.size = Vector2(holder.size.x, 40))
	_cards[sp] = b
	return b


func pick(sp: String) -> void:
	_picked = sp
	for k in _cards.keys():
		UiStyle.style_button(_cards[k], Color("ffe3b3") if k == sp else UiStyle.WHITE, 28, 4)
	var def: Dictionary = PetSim.species_def(sp)
	var traits: Dictionary = def.get("traits", {})
	var tcfg: Dictionary = PetSim.cfg().get("traits", {})
	var words: Array = []
	for t in traits.keys():
		if float(traits[t]) >= 0.6:
			words.append(str(tcfg.get(t, {}).get("label", t)).to_lower())
	var home_text: String = {"cage": "Kafeste yaşar.", "bowl": "Fanusta yaşar."}.get(str(def.get("habitat", "floor")), "Evin içinde dolaşır.")
	_info.text = "%s: çoğunlukla %s. %s Yavruluktan yaşlılığa yaklaşık %d günde büyür." % [
		str(def.get("label", sp)), ", ".join(words) if not words.is_empty() else "sakin", home_text, int(def.get("life_days", 20))]
	if _cards.has(sp):
		UiStyle.pop(_cards[sp], 0.05)


func _on_adopt() -> void:
	if _picked == "":
		return
	var p: Dictionary = GameState.adopt_pet(_picked, _name.text)
	if p.is_empty():
		_info.text = "Şu an sahiplenemezsin."
		return
	close()
