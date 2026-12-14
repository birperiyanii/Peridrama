class_name SkyView
extends Control
## Pencerelerden ve bahçeden görünen gökyüzü. Gerçek yerel saate göre gündüz, gün batımı,
## gece (yıldızlar ve ay) çizilir. Oda görselleri bu katmanın üstündedir.

var hour: float = 12.0:
	set(v):
		if absf(v - hour) > 0.01:
			hour = v
			queue_redraw()

var weather: String = "sunny":
	set(v):
		if v != weather:
			weather = v
			if _fx != null:
				_fx.kind = v
			queue_redraw()

## Nadir olay: yağmurdan sonra gökkuşağı.
var rainbow: bool = false:
	set(v):
		if v != rainbow:
			rainbow = v
			queue_redraw()

var _stars: PackedVector2Array = PackedVector2Array()
var _fx: WeatherFx


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		_stars.append(Vector2(rng.randf(), rng.randf() * 0.6))
	resized.connect(queue_redraw)
	_fx = WeatherFx.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.kind = weather
	add_child(_fx)


func _colors() -> Array:
	var day := [Color("7cc8ff"), Color("d9f1ff")]
	var dusk := [Color("ff9a76"), Color("ffd6a5")]
	var night := [Color("0f1a3d"), Color("2b3a6b")]
	if hour >= 7.0 and hour < 17.0:
		return day
	if hour >= 17.0 and hour < 19.5:
		var f: float = (hour - 17.0) / 2.5
		return [day[0].lerp(dusk[0], f), day[1].lerp(dusk[1], f)]
	if hour >= 19.5 and hour < 21.0:
		var f2: float = (hour - 19.5) / 1.5
		return [dusk[0].lerp(night[0], f2), dusk[1].lerp(night[1], f2)]
	if hour >= 5.5 and hour < 7.0:
		var f3: float = (hour - 5.5) / 1.5
		return [night[0].lerp(dusk[0], f3), night[1].lerp(dusk[1], f3)]
	return night


func is_night() -> bool:
	return hour >= 20.0 or hour < 6.0


func _cloudy() -> bool:
	return weather != "sunny"


func _draw() -> void:
	var c: Array = _colors()
	if _cloudy():
		var grey := Color("9aa6bd") if weather != "snow" else Color("c9d3e0")
		c = [c[0].lerp(grey, 0.6), c[1].lerp(grey, 0.5)]
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	var cols := PackedColorArray([c[0], c[0], c[1], c[1]])
	draw_polygon(pts, cols)
	var s: float = maxf(size.x / 720.0, size.y / 1280.0)
	if is_night():
		for p in _stars:
			draw_circle(Vector2(p.x * size.x, p.y * size.y), 2.5 * s, Color(1, 1, 1, 0.85), true, -1.0, true)
		var moon := Vector2(size.x * 0.72, size.y * 0.27)
		draw_circle(moon, 46.0 * s, Color("fff6c9"), true, -1.0, true)
		draw_circle(moon + Vector2(20, -10) * s, 40.0 * s, c[0], true, -1.0, true)
	elif hour >= 6.0 and hour < 19.0 and weather in ["sunny", "cloudy"]:
		var sun := Vector2(size.x * 0.72, size.y * 0.25)
		draw_circle(sun, 64.0 * s, Color(1.0, 0.86, 0.4, 0.35), true, -1.0, true)
		draw_circle(sun, 46.0 * s, Color("ffd166"), true, -1.0, true)
	if rainbow and not is_night():
		var center := Vector2(size.x * 0.42, size.y * 0.5)
		var bands: Array = [Color("ff6b6b"), Color("ffa94d"), Color("ffd166"), Color("6cc070"), Color("8fd3ff"), Color("a78bfa")]
		for i in bands.size():
			var col: Color = bands[i]
			col.a = 0.55
			draw_arc(center, (300.0 - i * 18.0) * s, PI, TAU, 48, col, 18.0 * s, true)
	if _cloudy():
		var cc := Color(1, 1, 1, 0.92) if weather in ["cloudy", "snow"] else Color("d5dbe6")
		for p in [Vector2(0.2, 0.2), Vector2(0.62, 0.3), Vector2(0.88, 0.16), Vector2(0.4, 0.42)]:
			var o := Vector2(p.x * size.x, p.y * size.y)
			for b in [Vector2(-40, 0), Vector2(0, -22), Vector2(40, 0), Vector2(0, 8)]:
				draw_circle(o + b * s, 40.0 * s, cc, true, -1.0, true)
