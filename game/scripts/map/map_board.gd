class_name MapBoard
extends Node2D

## 地图棋盘：白底灰边圆角格 + 底部黑影。
## 攻方路线格叠半透明着色；城门格画朱漆门板。路线格不可摆守方。

@export var level_path: String = "res://data/level_01.json"

const CELL_FILL := Color("#ffffff")
const CELL_LINE := Color("#9a9a9a")
const CELL_SHADOW := Color(0, 0, 0, 0.28)
## 路线提示色：朱，半透明叠在白底上
const ROUTE_TINT := Color(GridStyle.ZHU.r, GridStyle.ZHU.g, GridStyle.ZHU.b, 0.28)

var level: LevelData
var pitch := GridStyle.PITCH
var cell_size := float(GridStyle.PITCH - GridStyle.GAP)

var _cell: StyleBoxFlat
var _shadow: StyleBoxFlat
var _route: StyleBoxFlat
var _gate_leaf: StyleBoxFlat


func _ready() -> void:
	level = LevelData.load_file(level_path)
	if level == null:
		return
	pitch = level.cell
	cell_size = float(pitch - GridStyle.GAP)
	_build_styles()
	queue_redraw()


func _build_styles() -> void:
	_shadow = GridStyle.box(CELL_SHADOW, Color(0, 0, 0, 0), 0)
	_cell = GridStyle.box(CELL_FILL, CELL_LINE)
	_route = GridStyle.box(ROUTE_TINT, Color(0, 0, 0, 0), 0)
	_gate_leaf = GridStyle.box(GridStyle.ZHU, Color(0, 0, 0, 0), 0, 4)


func _draw() -> void:
	if level == null:
		return
	for y in level.rows:
		for x in level.cols:
			var c := Vector2i(x, y)
			if not level.has_cell(c):
				continue
			var rect := cell_rect(c)
			draw_style_box(_shadow, Rect2(rect.position + Vector2(0, 3), rect.size))
			draw_style_box(_cell, rect)
			if level.is_route_cell(c):
				draw_style_box(_route, rect)
			if level.kind_at(c) == LevelData.GATE:
				_draw_gate_leaves(rect)


func cell_rect(c: Vector2i) -> Rect2:
	var half := float(GridStyle.GAP) * 0.5
	return Rect2(
		Vector2(c.x * pitch, c.y * pitch) + Vector2(half, half),
		Vector2(cell_size, cell_size))


func _draw_gate_leaves(rect: Rect2) -> void:
	var inset := rect.size.x * 0.18
	var leaf_h := rect.size.y - inset * 2.0
	var leaf_w := (rect.size.x - inset * 2.0 - 4.0) * 0.5
	draw_style_box(_gate_leaf, Rect2(
		rect.position + Vector2(inset, inset), Vector2(leaf_w, leaf_h)))
	draw_style_box(_gate_leaf, Rect2(
		rect.position + Vector2(inset + leaf_w + 4.0, inset), Vector2(leaf_w, leaf_h)))
