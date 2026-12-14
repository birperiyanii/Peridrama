class_name MemoryGame
extends MiniGame
## Hafıza Kartları (Günlük Oyun): kartları çevir, eşlerini bul. Süre sınırı yok; az hamle
## ve kısa süre daha çok puan getirir. Çıkarsan bulduğun eşler kadar puan alırsın.

const ICON_POOL: Array[String] = [
	"item_apple", "item_cookie", "item_cake", "item_ball", "item_book", "item_milk",
	"mg_star", "mg_duck", "mg_flower", "mg_note", "mg_icecream", "mg_leaf",
]

var deck: MemoryDeck
var _grid: GridContainer
var _buttons: Array[Button] = []
var _faces: Array[TextureRect] = []
var _elapsed: float = 0.0
var _locked: bool = false
var _back: Texture2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_back = UiStyle.tex(MiniGames.icon_path("mg_card_back"))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_grid = GridContainer.new()
	_grid.columns = int(def.get("columns", 3))
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	center.add_child(_grid)
	resized.connect(_fit)


func _reset() -> void:
	_rng.randomize()
	_elapsed = 0.0
	_locked = false
	deck = MemoryDeck.new(Array(ICON_POOL), int(def.get("pairs", 6)), _rng)
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_faces.clear()
	for i in deck.cards.size():
		var b := Button.new()
		UiStyle.style_button(b, Color("f6f0ff"), 24, 5)
		b.focus_mode = Control.FOCUS_NONE
		var face := TextureRect.new()
		face.texture = _back
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(face)
		var idx: int = i
		b.pressed.connect(func() -> void: flip(idx))
		_grid.add_child(b)
		_buttons.append(b)
		_faces.append(face)
	_fit()


func _fit() -> void:
	if _grid == null or deck == null:
		return
	var cols: int = _grid.columns
	var rows: int = int(ceil(float(deck.cards.size()) / float(cols)))
	var w: float = (size.x - 60.0 - 16.0 * (cols - 1)) / float(cols)
	var h: float = (size.y - 60.0 - 16.0 * (rows - 1)) / float(rows)
	var s: float = clampf(minf(w, h), 80.0, 190.0)
	for b in _buttons:
		b.custom_minimum_size = Vector2(s, s)
		b.pivot_offset = Vector2(s, s) / 2.0
	for f in _faces:
		f.offset_left = s * 0.12
		f.offset_top = s * 0.12
		f.offset_right = -s * 0.12
		f.offset_bottom = -s * 0.12


func _process(delta: float) -> void:
	if running:
		_elapsed += delta


func flip(i: int) -> String:
	if not running or _locked:
		return "ignored"
	var r: String = deck.flip(i)
	if r == "ignored":
		return r
	_show_face(i, true)
	match r:
		"match":
			score = deck.matched_pairs() * 10
			score_changed.emit(score)
			for j in deck.cards.size():
				if deck.matched[j] and _buttons[j].modulate.a > 0.9:
					_celebrate(j)
			if deck.is_complete():
				score = deck.score(_elapsed)
				score_changed.emit(score)
				cheer.emit("great")
				get_tree().create_timer(0.6).timeout.connect(stop)
			else:
				cheer.emit("good")
		"miss":
			_locked = true
			var a: int = int(deck.open[0])
			var b: int = int(deck.open[1])
			get_tree().create_timer(0.75).timeout.connect(func() -> void:
				deck.hide_open()
				_show_face(a, false)
				_show_face(b, false)
				_locked = false)
	return r


func _show_face(i: int, face_up: bool) -> void:
	var b: Button = _buttons[i]
	var f: TextureRect = _faces[i]
	var tw := b.create_tween()
	tw.tween_property(b, "scale:x", 0.0, 0.09)
	tw.tween_callback(func() -> void:
		f.texture = UiStyle.tex(MiniGames.icon_path(str(deck.cards[i]))) if face_up else _back
		var col: Color = Color("d9f5dc") if bool(deck.matched[i]) else (UiStyle.WHITE if face_up else Color("f6f0ff"))
		UiStyle.style_button(b, col, 24, 5))
	tw.tween_property(b, "scale:x", 1.0, 0.09)


func _celebrate(j: int) -> void:
	var b: Button = _buttons[j]
	b.modulate.a = 0.85
	UiStyle.style_button(b, Color("d9f5dc"), 24, 5)
	UiStyle.pop(b, 0.12)


## Test ve ekran görüntüsü için: belirli kartları açık gösterir.
func reveal(indices: Array) -> void:
	for i in indices:
		_show_face(int(i), true)
