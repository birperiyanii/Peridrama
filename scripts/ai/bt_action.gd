class_name BTAction
extends BTNode
## Bir Callable çağıran yaprak düğüm. Callable (ctx: Dictionary, dt: float) -> int almalıdır.

var _fn: Callable


func _init(p_fn: Callable) -> void:
	_fn = p_fn


func tick(ctx: Dictionary, dt: float) -> int:
	return int(_fn.call(ctx, dt))
