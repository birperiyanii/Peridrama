class_name WeatherFx
extends Control
## Yağmur, kar ve fırtına efekti (basit parçacıklar). Bahçede odanın önünde,
## diğer odalarda gökyüzü katmanında (pencerelerden görünür) çizilir.

var kind: String = "sunny":
	set(v):
		if v != kind:
			kind = v
			_reset()

var _drops: Array = []
var _flash: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset()


func _reset() -> void:
	_drops.clear()
	var n: int = 0
	if kind == "rain" or kind == "storm":
		n = 90
	elif kind == "snow":
		n = 70
	for i in n:
		_drops.append(Vector3(randf(), randf(), randf_range(0.6, 1.4)))


func _process(delta: float) -> void:
	_t += delta
	if _drops.is_empty() and _flash <= 0.0:
		return
	var speed: float = 1.1 if kind != "snow" else 0.12
	for i in _drops.size():
		var d: Vector3 = _drops[i]
		d.y += delta * speed * d.z
		if kind == "snow":
			d.x += sin(_t * 1.5 + float(i)) * delta * 0.02
		if d.y > 1.0:
			d.y -= 1.0
			d.x = randf()
		_drops[i] = d
	if kind == "storm" and randf() < delta * 0.15:
		_flash = 0.25
	_flash = maxf(0.0, _flash - delta)
	queue_redraw()


func _draw() -> void:
	for d in _drops:
		var p := Vector2(d.x * size.x, d.y * size.y)
		if kind == "snow":
			draw_circle(p, 4.0 * d.z, Color(1, 1, 1, 0.9), true, -1.0, true)
		else:
			draw_line(p, p + Vector2(-6, 26) * d.z, Color(0.75, 0.85, 1.0, 0.7), 3.0, true)
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash * 1.6))
