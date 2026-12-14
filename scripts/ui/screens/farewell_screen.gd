class_name FarewellScreen
extends Control
## Veda ekranı: hayatın özeti (biyografi), anma seçimi (bahçeye defnet ya da müzede
## ölümsüzleştir) ve Yaşam Arşivi'ne kayıt. Karanlık değil, sıcak ve sakin bir ekran.

signal done

var _bio: VBoxContainer
var _choices: HBoxContainer
var _final: Label
var _menu_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var c: CharacterData = GameState.character
	var bg := ColorRect.new()
	bg.color = Color("ffe8d1")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sky := SkyView.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.hour = 18.2
	sky.modulate.a = 0.6
	add_child(sky)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 26)
	m.add_theme_constant_override("margin_top", 40)
	m.add_theme_constant_override("margin_bottom", 26)
	add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	m.add_child(col)
	col.add_child(UiStyle.title("Hoşça kal, %s" % c.display_name, 58))
	var ended: float = float(c.life_end.get("ended_at", GameState.now()))
	var sub := UiStyle.label("%d yaş · %d gün" % [int(c.age_years(ended)), int(maxf(1.0, (ended - c.birth_unix) / 86400.0))], 28, UiStyle.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 260)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(holder)
	var ch := CartoonCharacter.new()
	ch.interactive = false
	holder.add_child(ch)
	ch.setup(c.appearance)
	ch.set_stage(c.stage(ended))
	ch.set_state("", "calm")
	ch.scale = Vector2(0.5, 0.5)
	holder.resized.connect(func() -> void:
		ch.position = Vector2(holder.size.x / 2.0, holder.size.y) - ch.pivot_offset)
	var card := UiStyle.panel(Color("fffaf2"), 34)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(card)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	_bio = VBoxContainer.new()
	_bio.add_theme_constant_override("separation", 10)
	_bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_bio)
	var paras: Array = LifeArchive.biography(c, ended, "grave")
	for i in paras.size() - 1:
		var l := UiStyle.label(str(paras[i]), 25)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bio.add_child(l)
	var ask := UiStyle.label("Onu nasıl anmak istersin?", 26, Color("b5536a"))
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ask)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", 14)
	col.add_child(_choices)
	var g := UiStyle.pill_button("Bahçeye defnet", Color("d9f5dc"), "res://assets/ui/grave.svg", 24, 92)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.pressed.connect(func() -> void: choose("grave"))
	_choices.add_child(g)
	var mu := UiStyle.pill_button("Müzede ölümsüzleştir", Color("fff0b8"), "res://assets/ui/museum.svg", 24, 92)
	mu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mu.pressed.connect(func() -> void: choose("museum"))
	_choices.add_child(mu)
	_final = UiStyle.label("", 26, Color("3d8a5f"))
	_final.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final.visible = false
	col.add_child(_final)
	_menu_btn = UiStyle.pill_button("Yaşam Arşivi'ne kaydedildi · Ana menü", UiStyle.GREEN, "res://assets/ui/app_archive.svg", 26, 92)
	_menu_btn.visible = false
	_menu_btn.pressed.connect(func() -> void: done.emit())
	col.add_child(_menu_btn)


func choose(choice: String) -> bool:
	var entry: Dictionary = GameState.finish_life(choice)
	if entry.is_empty():
		_final.text = "Arşive yazılamadı. Kayıt korunuyor; tekrar deneyebilirsin."
		_final.visible = true
		return false
	_choices.visible = false
	_final.text = str(LifeEnd.cfg().get("grave_text" if choice == "grave" else "museum_text", ""))
	_final.visible = true
	_menu_btn.visible = true
	UiStyle.pop(_menu_btn, 0.1)
	return true
