class_name BTSequence
extends BTNode
## Çocuklarını sırayla çalıştırır; biri FAILURE verirse durur, RUNNING ise bekler.

var children: Array[BTNode] = []
var _index: int = 0


func add(node: BTNode) -> BTSequence:
	children.append(node)
	return self


func tick(ctx: Dictionary, dt: float) -> int:
	while _index < children.size():
		var status: int = children[_index].tick(ctx, dt)
		if status == RUNNING:
			return RUNNING
		if status == FAILURE:
			reset()
			return FAILURE
		_index += 1
	reset()
	return SUCCESS


func reset() -> void:
	_index = 0
	for child in children:
		child.reset()
