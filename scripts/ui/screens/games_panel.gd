class_name GamesPanel
extends OverlayPanel
## Mini oyunlar: Birlikte Oyun, Günlük Oyunlar, Özel Etkinlik. Birlikte oyunlarda karakter
## oynamak isteyip istemediğine kendisi karar verir. Hiçbir oyun zorunlu değildir.

signal play(game_id: String)


func _init() -> void:
	title_text = "Oyunlar"
	title_icon = "res://assets/ui/app_games.svg"
	card_color = Color("f1ebff")
	card_height_ratio = 0.86


func _build() -> void:
	var c: CharacterData = GameState.character
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	for cat in ["together", "daily", "special"]:
		var info: Dictionary = MiniGames.category_info(cat)
		col.add_child(UiStyle.label(str(info.get("label", cat)), 30))
		var hint := UiStyle.label(str(info.get("hint", "")), 20, UiStyle.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(hint)
		for g in MiniGames.games():
			if str(g.get("category", "")) == cat:
				col.add_child(_game_card(c, g))
	var skills := UiStyle.label(_skills_text(c), 20, UiStyle.MUTED)
	skills.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(skills)


func _game_card(c: CharacterData, g: Dictionary) -> Control:
	var id: String = str(g["id"])
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(str(g.get("color", "#ffffff"))).lerp(UiStyle.WHITE, 0.55), 28, 4, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(str(g.get("icon", "")))
	ic.custom_minimum_size = Vector2(84, 84)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var title: String = str(g.get("label", id))
	if id == "season_fest":
		title += " · " + str(GameState.weather.get("season", ""))
	info.add_child(UiStyle.label(title, 28))
	var desc := UiStyle.label(str(g.get("desc", "")), 19, UiStyle.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	var today: bool = str(c.minigames.get(id, {}).get("last_day", "")) == LifeClock.local_date_key(GameState.now())
	var meta: String = "En iyi: %d · %d kez oynandı" % [MiniGames.best(c, id), MiniGames.plays(c, id)]
	if not today:
		meta += " · bugünün Altını hazır"
	info.add_child(UiStyle.label(meta, 19, Color("6b4fb8")))
	var b := UiStyle.pill_button("Oyna", UiStyle.GREEN, "", 26, 70)
	b.custom_minimum_size.x = 120
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: play.emit(id))
	row.add_child(b)
	return card


func _skills_text(c: CharacterData) -> String:
	var names: Dictionary = MiniGames.cfg().get("skills", {})
	var parts: Array = []
	for s in names.keys():
		parts.append("%s %d%%" % [str(names[s].get("label", s)), int(round(100.0 * float(c.skills.get(s, 0.0))))])
	return "%s becerileri: %s" % [UiStyle.genitive(c.display_name), ", ".join(parts)]
