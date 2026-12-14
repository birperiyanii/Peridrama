class_name MiniGameScreen
extends Control
## Mini oyun ekranı: üst çubuk (çıkış, ad, puan, süre), oyun alanı, birlikte oyunlarda köşede
## karakter (sevinir, üzülür), başlangıç geri sayımı ve sonuç kartı (puan, rekor, ödül).
## Çıkış her zaman serbesttir; o ana kadarki puan sayılır, ceza yoktur.

signal closed

var game_id: String = ""
var together: bool = false
var game: MiniGame
var _def: Dictionary = {}
var _score_label: Label
var _time_label: Label
var _time_pill: Control
var _countdown: Label
var _result: Control = null
var _character: CartoonCharacter = null
var _bubble: SpeechBubble
var last_reward: Dictionary = {}


func _init(p_game_id: String = "", p_together: bool = false) -> void:
	game_id = p_game_id
	together = p_together


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_def = MiniGames.game_def(game_id)
	var bg := ColorRect.new()
	var base: Color = Color(str(_def.get("color", "#8fd3ff")))
	if game_id == "season_fest":
		base = {"Kış": Color("bfe3ff"), "İlkbahar": Color("ffd6e5"), "Yaz": Color("ffe7a3"), "Sonbahar": Color("ffd2a8")}.get(
			str(GameState.weather.get("season", "")), base)
	bg.color = base.lerp(UiStyle.WHITE, 0.45)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# oyun alanı
	var c: CharacterData = GameState.character
	var stage: String = c.stage(GameState.now()) if c != null else "childhood"
	var items: Array = MiniGames.theme_items(game_id, stage, str(GameState.weather.get("season", "")))
	match game_id:
		"bubble_pop":
			game = BubbleGame.new()
		"memory_cards":
			game = MemoryGame.new()
		_:
			game = CatchGame.new()
	game.setup(_def, items)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.offset_top = 132
	add_child(game)
	game.score_changed.connect(func(s: int) -> void: _score_label.text = str(s))
	game.time_changed.connect(func(t: float) -> void: _time_label.text = str(int(ceil(t))))
	game.finished.connect(_on_finished)
	game.cheer.connect(_on_cheer)
	# birlikte oyunda karakter köşede
	if together and c != null:
		_character = CartoonCharacter.new()
		_character.interactive = false
		_character.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_character)
		_character.setup(c.appearance)
		_character.set_stage(stage)
		_character.set_state("play_together", "excitement")
		_character.scale = Vector2(0.4, 0.4)
		resized.connect(_place_character)
		_place_character.call_deferred()
	_bubble = SpeechBubble.new("speech")
	_bubble.tail_left = true
	add_child(_bubble)
	_build_top_bar()
	_countdown = UiStyle.title("", 110)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_countdown.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_countdown)
	_begin()


func _place_character() -> void:
	if _character == null:
		return
	# Ölçek pivot (ayaklar) etrafında uygulanır; görünen sol üst köşe = konum + pivot * (1 - ölçek).
	var visible_size: Vector2 = CartoonCharacter.BASE_SIZE * _character.scale
	var top_left := Vector2(14.0, size.y - visible_size.y - 14.0)
	_character.position = top_left - _character.pivot_offset * (Vector2.ONE - _character.scale)


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 16
	bar.offset_right = -16
	bar.offset_top = 22
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var close_b := UiStyle.round_button(UiStyle.tex("res://assets/ui/icon_close.svg"), 80, UiStyle.PINK)
	close_b.pressed.connect(close)
	bar.add_child(close_b)
	var title := UiStyle.label(str(_def.get("label", "")), 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar.add_child(title)
	var sp := _pill("res://assets/minigames/mg_star.svg")
	_score_label = sp.get_meta("label")
	bar.add_child(sp)
	_time_pill = _pill("res://assets/ui/icon_clock.svg")
	_time_label = _time_pill.get_meta("label")
	_time_pill.visible = _def.has("duration")
	bar.add_child(_time_pill)


func _pill(icon: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.WHITE, 36, 5, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UiStyle.tex(icon)
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var l := UiStyle.label("0", 32)
	l.custom_minimum_size = Vector2(48, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	p.set_meta("label", l)
	return p


func _begin() -> void:
	if _result != null:
		_result.queue_free()
		_result = null
	_score_label.text = "0"
	_time_label.text = str(int(float(_def.get("duration", 0))))
	_countdown.visible = true
	var tw := create_tween()
	for t in ["3", "2", "1", "Başla!"]:
		tw.tween_callback(func() -> void:
			_countdown.text = t
			_countdown.reset_size()
			_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
			UiStyle.pop(_countdown, 0.2))
		tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		_countdown.visible = false
		game.start())


func _on_cheer(kind: String) -> void:
	if _character == null:
		return
	match kind:
		"good":
			_character.react("accepted", 0.9)
			_say(UiStyle.pick(["Harika!", "Süper!", "Aferin!"]))
		"great":
			_character.react("accepted", 1.2)
			_character.spawn_fx("res://assets/ui/fx_heart.svg", 4, 120.0)
			_say(UiStyle.pick(["İnanılmaz!", "Yaşasın!", "Çok iyisin!"]))
		"miss":
			_character.react("refused", 0.7)
			_say(UiStyle.pick(["Eyvah!", "Olsun!", "Hay aksi!"]))


func _say(text: String) -> void:
	if _character == null:
		return
	_bubble.show_text(text, null, 1.2, 260.0)
	var visible_size: Vector2 = CartoonCharacter.BASE_SIZE * _character.scale
	_bubble.position = Vector2(14.0 + visible_size.x * 0.8, size.y - visible_size.y - _bubble.size.y + 10.0)


func _on_finished(score: int) -> void:
	last_reward = GameState.finish_minigame(game_id, score, together)
	_show_result(score, last_reward)


func _show_result(score: int, reward: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.06, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_result = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var card := UiStyle.panel(UiStyle.PAPER, 40)
	card.custom_minimum_size = Vector2(minf(size.x - 60.0, 600.0), 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)
	var head := UiStyle.title("Oyun bitti!", 56)
	col.add_child(head)
	var sc := UiStyle.label("%d puan" % score, 44)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sc)
	var c: CharacterData = GameState.character
	var best_text: String = "Yeni rekor!" if bool(reward.get("new_best", false)) and score > 0 else "En iyi: %d" % MiniGames.best(c, game_id)
	var bl := UiStyle.label(best_text, 28, Color("6b4fb8"))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(bl)
	var amounts: Dictionary = reward.duplicate()
	amounts.erase("new_best")
	var rl := UiStyle.label("Kazandın: " + Wallet.price_text(amounts), 28, Color("3d8a5f"))
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rl)
	if together and c != null:
		var line := UiStyle.label("%s: “%s”" % [c.display_name, UiStyle.pick(["Çok eğlenceliydi!", "Yine oynayalım!", "Seninle oynamak güzel."])], 24, UiStyle.MUTED)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(line)
		if _character != null:
			_character.react("accepted", 1.5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var again := UiStyle.pill_button("Tekrar", UiStyle.YELLOW, "", 30, 88)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(_again)
	row.add_child(again)
	var done := UiStyle.pill_button("Bitti", UiStyle.GREEN, "", 30, 88)
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done.pressed.connect(close)
	row.add_child(done)
	UiStyle.pop(card, 0.08)


func _again() -> void:
	if together:
		var r: String = GameState.ask_to_play()
		if r != "accepted":
			_say("Biraz dinlenelim mi?")
			close()
			return
	_begin()


func is_showing_result() -> bool:
	return _result != null


func close() -> void:
	if game != null and game.running:
		game.stop()
		return
	closed.emit()
	queue_free()
