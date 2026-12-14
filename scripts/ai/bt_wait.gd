class_name BTWait
extends BTNode
## Belirli bir süre (simülasyon saniyesi) bekleyen düğüm (örn. aktivite alanına yaklaşma).

var _duration: float
var _elapsed: float = 0.0


func _init(p_duration: float) -> void:
	_duration = p_duration


func tick(_ctx: Dictionary, dt: float) -> int:
	_elapsed += dt
	if _elapsed >= _duration:
		return SUCCESS
	return RUNNING


func reset() -> void:
	_elapsed = 0.0
