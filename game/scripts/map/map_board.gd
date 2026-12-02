class_name MapBoard
extends Node2D

## 地图棋盘：白底灰边圆角格 + 右下软落影。
## 路线朱色；出生点 / 城门都不垫白底格，只靠贴纸动画 / 城门贴图表达。
## 城门：门 + 矮血条整组收进格面内（血条在门下、不压门、不溢出）。

@export var level_path: String = "res://data/level_01.json"

const CELL_FILL := Color("#ffffff")
const CELL_LINE := Color("#9a9a9a")
## 路线提示色：朱，半透明叠在白底上
const ROUTE_TINT := Color(GridStyle.ZHU.r, GridStyle.ZHU.g, GridStyle.ZHU.b, 0.28)
const GATE_STRIP := preload("res://art/map/gate.png")
const GATE_FRAME := 88  ## 与 art/map/gate.png 单帧边长一致（AI 涂鸦贴纸）

var level: LevelData
var pitch := GridStyle.PITCH
var cell_size := float(GridStyle.PITCH - GridStyle.GAP)

var _cell: StyleBoxFlat
var _route: StyleBoxFlat


func _ready() -> void:
	level = LevelData.load_file(level_path)
	if level == null:
		return
	pitch = level.cell
	cell_size = float(pitch - GridStyle.GAP)
	_build_styles()
	queue_redraw()


func _build_styles() -> void:
	_cell = GridStyle.apply_shadow(GridStyle.box(CELL_FILL, CELL_LINE))
	_route = GridStyle.box(ROUTE_TINT, Color(0, 0, 0, 0), 0)


func _draw() -> void:
	if level == null:
		return
	for y in level.rows:
		for x in level.cols:
			var c := Vector2i(x, y)
			if not level.has_cell(c):
				continue
			var rect := cell_rect(c)
			# 城门 / 出生点：不画白底格
			if level.kind_at(c) == LevelData.GATE:
				_draw_gate(rect)
				continue
			if level.is_spawn_cell(c):
				continue  # 身份只靠 SpawnMark 涂鸦动画
			draw_style_box(_cell, rect)
			if level.is_route_cell(c):
				draw_style_box(_route, rect)


func cell_rect(c: Vector2i) -> Rect2:
	var half := float(GridStyle.GAP) * 0.5
	return Rect2(
		Vector2(c.x * pitch, c.y * pitch) + Vector2(half, half),
		Vector2(cell_size, cell_size))


## 城门：整组（贴纸 + 间隙 + 血条）收进格面；血条在门下且不压门。
func _draw_gate(rect: Rect2) -> void:
	var pad_top := 2.0
	var pad_bottom := 4.0
	var gap := 2.0
	var bar_h := HpBar.SIZE.y
	var bar_w := HpBar.SIZE.x
	# 先留给血条与边距，再决定门边长（≤ 格面、≤ 素材边）
	var side := minf(
		float(GATE_FRAME),
		rect.size.y - pad_top - pad_bottom - gap - bar_h)
	side = minf(side, rect.size.x - 4.0)
	side = maxf(8.0, floorf(side))  # 整数边，避免亚像素糊边
	var stack := side + gap + bar_h
	var inner_h := rect.size.y - pad_top - pad_bottom
	var top := rect.position.y + pad_top + maxf(0.0, (inner_h - stack) * 0.5)
	var dest := Rect2(
		Vector2(floorf(rect.position.x + (rect.size.x - side) * 0.5), floorf(top)),
		Vector2(side, side))
	var stage := _gate_stage()
	var src := Rect2(stage * GATE_FRAME, 0, GATE_FRAME, GATE_FRAME)
	draw_texture_rect_region(GATE_STRIP, dest, src)
	var bar_pos := Vector2(
		floorf(rect.position.x + (rect.size.x - bar_w) * 0.5),
		dest.end.y + gap)
	bar_pos.y = minf(bar_pos.y, rect.end.y - pad_bottom - bar_h)
	HpBar.draw(self, bar_pos, level.gate_hp_ratio(), 1.0)


## 血量三档：>66% 完好 · >33% 裂纹 · ≤33% 破损。
func _gate_stage() -> int:
	var ratio := level.gate_hp_ratio()
	if ratio <= 0.33:
		return 2
	if ratio <= 0.66:
		return 1
	return 0
