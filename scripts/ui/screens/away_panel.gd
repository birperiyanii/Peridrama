class_name AwayPanel
extends OverlayPanel
## "Sen yokken" kartı: ne kadar süre geçtiği, karakterin en çok ne yaptığı (simgeli) ve şu anki hâli.

var summary: Dictionary = {}


func _init() -> void:
	title_text = "Sen yokken"
	title_icon = "res://assets/ui/icon_clock.svg"
	card_color = Color("fff3d6")
	card_height_ratio = 0.62


func _build() -> void:
	var c: CharacterData = GameState.character
	if c == null:
		return
	var preview_holder := Control.new()
	preview_holder.custom_minimum_size = Vector2(0, 250)
	preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(preview_holder)
	var ch := CartoonCharacter.new()
	ch.interactive = false
	preview_holder.add_child(ch)
	ch.setup(c.appearance)
	ch.set_stage(c.stage(GameState.now()))
	ch.set_state("", str(summary.get("dominant_emotion", "calm")))
	ch.scale = Vector2(0.46, 0.46)
	preview_holder.resized.connect(func() -> void:
		ch.position = Vector2(preview_holder.size.x / 2.0 - 200.0, preview_holder.size.y - 520.0))
	var hours: float = float(summary.get("hours", 0.0))
	var when: String = "%d dakika" % int(hours * 60.0) if hours < 1.0 else ("%.1f saat" % hours if hours < 48.0 else "%d gün" % int(hours / 24.0))
	var head := UiStyle.label("%s geçti. %s kendi hayatını sürdürdü." % [when, c.display_name], 28)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(head)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_theme_constant_override("v_separation", 10)
	content.add_child(chips)
	for id in summary.get("top_activities", []):
		chips.add_child(_chip(str(id)))
	var pet_tops: Dictionary = summary.get("pets", {})
	for pet_id in pet_tops.keys():
		var pet: Dictionary = PetSim.find(c, str(pet_id))
		if pet.is_empty():
			continue
		var pl := UiStyle.label("%s çoğunlukla: %s" % [str(pet["name"]), PetSim.activity_label(str(pet_tops[pet_id])).to_lower()], 24, UiStyle.MUTED)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(pl)
	var mood := UiStyle.label("Şu an kendini %s hissediyor." % EmotionSystem.label(str(summary.get("dominant_emotion", "calm"))), 26, UiStyle.MUTED)
	mood.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(mood)
	var ok := UiStyle.pill_button("Merhaba!", UiStyle.GREEN, "", 34, 96)
	ok.pressed.connect(close)
	content.add_child(ok)


func _chip(activity: String) -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(UiStyle.WHITE, 30, 4, 3)
	sb.content_margin_left = 12
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	var prop: String = RoomActivity.prop_for(activity)
	var ic := TextureRect.new()
	ic.texture = UiStyle.item_tex(prop) if prop != "" else UiStyle.tex("res://assets/ui/need_energy.svg")
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var l := UiStyle.label(ActivityDB.label(activity), 22)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	return p
