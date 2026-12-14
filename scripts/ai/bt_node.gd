class_name BTNode
extends RefCounted
## Behavior Tree temel düğümü. Utility AI "ne yapılacağını" seçer, Behavior Tree
## seçilen davranışın "nasıl" uygulanacağını yönetir.

const SUCCESS := 0
const FAILURE := 1
const RUNNING := 2


func tick(_ctx: Dictionary, _dt: float) -> int:
	return SUCCESS


func reset() -> void:
	pass
