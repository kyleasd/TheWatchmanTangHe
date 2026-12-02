class_name SpawnMarks
extends Node2D

## 按关卡 routes 的起点，在每条路的刷出格心摆一枚涂鸦出生点动画（不垫白底格）。

var _marks: Array = []


func _ready() -> void:
	_place.call_deferred()


func _place() -> void:
	var board := get_parent() as MapBoard
	if board == null or board.level == null:
		return
	for key in board.level.routes.keys():
		var pts: Array = board.level.routes[key]
		if pts.is_empty():
			continue
		var cell: Vector2i = pts[0]
		var mark := SpawnMark.new()
		mark.position = board.cell_rect(cell).get_center()
		add_child(mark)
		mark.play()
		_marks.append(mark)


func freeze_for_shot() -> void:
	for mark in _marks:
		mark.freeze_at(2)
