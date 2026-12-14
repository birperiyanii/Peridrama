class_name RoomView2D
extends RoomView
## 2D görünüm: odayı önden, düz çizimle gösterir. En hafif mod (düşük donanım).
## Geçici görsel: şekiller kodla çizilir. Nihai sanatta 3D modellerden üretilmiş
## sprite'lar kullanılacak (bkz. ART_DIRECTION.md).

var _pos: Vector2 = Vector2(-1, -1)
var _t: float = 0.0


func view_mode() -> String:
	return "2d"


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	var target: Vector2 = _target_pos()
	if _pos.x < 0.0:
		_pos = target
	_pos = _pos.lerp(target, clampf(delta * 2.5, 0.0, 1.0))
	queue_redraw()


## Ortak yerleşimdeki derinliği (0 arka .. 1 ön) ekranda zemin yüksekliğine çevirir.
func _target_pos() -> Vector2:
	var spot: Vector2 = RoomView.spot_for(activity_id, _t)
	return Vector2(size.x * spot.x, size.y * (0.55 + 0.30 * spot.y))


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	# Duvar ve zemin
	draw_rect(Rect2(0, 0, w, h * 0.55), Color("e8dcc8"))
	draw_rect(Rect2(0, h * 0.55, w, h * 0.45), Color("b98f68"))
	# Pencere (gün/gece rengi)
	var sky: Color = Color("1b2540").lerp(Color("9ed4ff"), RoomView.day_amount(hour))
	draw_rect(Rect2(w * 0.08, h * 0.08, w * 0.22, h * 0.24), Color("7a5c3e"))
	draw_rect(Rect2(w * 0.09, h * 0.09, w * 0.20, h * 0.22), sky)
	# Koltuk
	draw_rect(Rect2(w * 0.08, h * 0.52, w * 0.40, h * 0.16), Color("5b7fa6"))
	draw_rect(Rect2(w * 0.08, h * 0.46, w * 0.40, h * 0.08), Color("4a6a8c"))
	# Televizyon
	draw_rect(Rect2(w * 0.52, h * 0.30, w * 0.26, h * 0.18), Color("222222"))
	var screen: Color = Color("6ec1ff") if RoomView.tv_on(activity_id) else Color("333a44")
	draw_rect(Rect2(w * 0.53, h * 0.31, w * 0.24, h * 0.16), screen)
	# Kitaplık
	draw_rect(Rect2(w * 0.82, h * 0.18, w * 0.14, h * 0.40), Color("6b4a2e"))
	for i in 4:
		draw_rect(Rect2(w * 0.83, h * (0.20 + 0.09 * i), w * 0.12, h * 0.05), Color("c9a36b"))
	# Masa
	draw_rect(Rect2(w * 0.40, h * 0.76, w * 0.20, h * 0.04), Color("7a5c3e"))

	_draw_character()

	# Gece karartması
	var night: float = RoomView.night_amount(hour)
	if night > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.08, 0.2, 0.45 * night))


func _draw_character() -> void:
	var bob: float = sin(_t * 2.0) * 3.0
	var p: Vector2 = _pos + Vector2(0, bob)
	var font: Font = ThemeDB.fallback_font
	if RoomView.is_sleeping(activity_id):
		# Koltukta yatıyor
		draw_rect(Rect2(p.x - 70, p.y - 24, 110, 44), Color("e0a96d"))
		draw_circle(Vector2(p.x - 82, p.y - 2), 28, skin_color)
		draw_arc(Vector2(p.x - 82, p.y - 8), 28, PI, TAU, 16, hair_color, 10.0)
		draw_line(Vector2(p.x - 92, p.y), Vector2(p.x - 78, p.y), Color("222222"), 3.0)
		draw_string(font, Vector2(p.x - 40, p.y - 50 + bob), "Zzz", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("ffffffcc"))
	else:
		# Gövde
		draw_rect(Rect2(p.x - 30, p.y - 10, 60, 80), Color("e0a96d"))
		# Kafa
		var head: Vector2 = Vector2(p.x, p.y - 44)
		draw_circle(head, 42, skin_color)
		draw_arc(head, 42, PI, TAU, 24, hair_color, 14.0)
		# Gözler
		draw_circle(head + Vector2(-14, -4), 4.5, Color("222222"))
		draw_circle(head + Vector2(14, -4), 4.5, Color("222222"))
		_draw_mouth(head + Vector2(0, 16))
	if char_name != "":
		draw_string(font, Vector2(p.x - 60, p.y + 100), char_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color("33322e"))


func _draw_mouth(c: Vector2) -> void:
	var col := Color("7a2e2e")
	match emotion:
		"happiness", "excitement":
			draw_arc(c + Vector2(0, -6), 14, 0.15 * PI, 0.85 * PI, 12, col, 3.0)
		"calm":
			draw_arc(c + Vector2(0, -3), 10, 0.25 * PI, 0.75 * PI, 8, col, 3.0)
		"sadness", "loneliness", "anxiety":
			draw_arc(c + Vector2(0, 10), 12, 1.15 * PI, 1.85 * PI, 12, col, 3.0)
		"anger":
			draw_line(c + Vector2(-12, 4), c + Vector2(12, 4), col, 4.0)
		_:
			draw_line(c + Vector2(-10, 2), c + Vector2(10, 2), col, 3.0)
