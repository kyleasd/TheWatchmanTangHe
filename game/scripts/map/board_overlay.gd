class_name BoardOverlay
extends Node2D

## 格子的悬停与选中：给棋盘一层可交互的薄壳，不做框选。

signal cell_focused(cell: Vector2i)

var board: MapBoard
var hover_cell := Vector2i(-1, -1)
var selected_cell := Vector2i(-1, -1)

var _hover_style: StyleBoxFlat
var _select_style: StyleBoxFlat


func _ready() -> void:
	board = get_parent() as MapBoard
	_hover_style = GridStyle.box(Color(0, 0, 0, 0), GridStyle.ZHU, 2, GridStyle.RADIUS - 2)
	_select_style = GridStyle.box(Color(GridStyle.ZHU, 0.06), Color(0, 0, 0, 0), 0, GridStyle.RADIUS - 1)


func _process(_delta: float) -> void:
	if board == null or board.level == null:
		set_process(false)
		return
	var local := board.get_local_mouse_position()
	var c := Vector2i(floori(local.x / board.pitch), floori(local.y / board.pitch))
	if not board.level.has_cell(c):
		c = Vector2i(-1, -1)
	if c != hover_cell:
		hover_cell = c
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if hover_cell.x >= 0:
			selected_cell = hover_cell
			queue_redraw()
			cell_focused.emit(selected_cell)


func _draw() -> void:
	if board == null or board.level == null:
		return
	if hover_cell.x >= 0 and hover_cell != selected_cell:
		draw_style_box(_hover_style, board.cell_rect(hover_cell))
	if selected_cell.x >= 0:
		var rect := board.cell_rect(selected_cell)
		draw_style_box(_select_style, rect)
		_draw_brackets(rect.grow(-6.0))


func _draw_brackets(r: Rect2) -> void:
	var arm := 14.0
	var col := GridStyle.ZHU
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var bl := Vector2(r.position.x, r.end.y)
	var br := r.end
	draw_line(tl, tl + Vector2(arm, 0), col, 3.0)
	draw_line(tl, tl + Vector2(0, arm), col, 3.0)
	draw_line(tr, tr + Vector2(-arm, 0), col, 3.0)
	draw_line(tr, tr + Vector2(0, arm), col, 3.0)
	draw_line(bl, bl + Vector2(arm, 0), col, 3.0)
	draw_line(bl, bl + Vector2(0, -arm), col, 3.0)
	draw_line(br, br + Vector2(-arm, 0), col, 3.0)
	draw_line(br, br + Vector2(0, -arm), col, 3.0)
