class_name MapBoard
extends Node2D

## 地图棋盘：每一格都是一枚圆角正方纸片，铺在纸面上。
## 不拼图、不用 TileMap/Terrain —— 城墙、城门、海、街全靠格子的填色与格口说话。

@export var level_path: String = "res://data/level_01.json"

var level: LevelData
var pitch := GridStyle.PITCH
var cell_size := float(GridStyle.PITCH - GridStyle.GAP)

var _styles: Dictionary = {}
var _shadow: StyleBoxFlat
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
	_shadow = GridStyle.box(Color(GridStyle.INK, 0.12), Color(0, 0, 0, 0), 0)
	_gate_leaf = GridStyle.box(GridStyle.ZHU, Color(0, 0, 0, 0), 0, 4)

	_styles[LevelData.LAND] = GridStyle.box(
		GridStyle.tint(GridStyle.ZHE, 0.22), GridStyle.tint(GridStyle.ZHE, 0.44))
	_styles[LevelData.ROAD] = GridStyle.box(
		GridStyle.tint(GridStyle.ZHE, 0.42), GridStyle.tint(GridStyle.ZHE, 0.64))
	_styles[LevelData.WATER] = GridStyle.box(
		GridStyle.tint(GridStyle.DIAN, 0.88), GridStyle.DIAN)
	_styles[LevelData.BEACH] = GridStyle.box(
		GridStyle.tint(GridStyle.ZHU, 0.10), GridStyle.tint(GridStyle.ZHU, 0.30))
	_styles[LevelData.GROUND] = GridStyle.box(
		GridStyle.PAPER, GridStyle.tint(GridStyle.ZHU, 0.22))
	_styles[LevelData.WALL] = GridStyle.box(GridStyle.INK, GridStyle.INK)
	_styles[LevelData.GATE_CLOSED] = GridStyle.box(GridStyle.INK, GridStyle.ZHU, 3)
	_styles[LevelData.GATE_OPEN] = GridStyle.box(
		GridStyle.tint(GridStyle.INK, 0.10), GridStyle.ZHU, 2)


func _draw() -> void:
	if level == null:
		return
	for y in level.rows:
		for x in level.cols:
			var c := Vector2i(x, y)
			var kind := level.kind_at(c)
			if kind == "" or kind == LevelData.VOID:
				continue
			var rect := cell_rect(c)
			draw_style_box(_shadow, Rect2(rect.position + Vector2(0, 3), rect.size))
			draw_style_box(_styles.get(kind, _styles[LevelData.LAND]), rect)
			if kind == LevelData.WALL:
				_draw_wall_damage(c, rect)
			elif kind == LevelData.GATE_CLOSED:
				_draw_gate_leaves(rect)
			elif kind == LevelData.GATE_OPEN:
				_draw_gate_sill(rect)


func cell_rect(c: Vector2i) -> Rect2:
	var half := float(GridStyle.GAP) * 0.5
	return Rect2(
		Vector2(c.x * pitch, c.y * pitch) + Vector2(half, half),
		Vector2(cell_size, cell_size))


## 城墙掉血：纸色的裂缝，血越少裂得越多。缺口的格子直接不画，露出纸底。
func _draw_wall_damage(c: Vector2i, rect: Rect2) -> void:
	var hp := level.segment_hp_at(c)
	if hp >= 0.999:
		return
	var p := rect.position
	var w := rect.size.x
	var h := rect.size.y
	draw_polyline(PackedVector2Array([
		p + Vector2(w * 0.30, h * 0.08),
		p + Vector2(w * 0.48, h * 0.36),
		p + Vector2(w * 0.36, h * 0.56),
		p + Vector2(w * 0.58, h * 0.92),
	]), Color(GridStyle.PAPER, 0.45), 2.0)
	if hp < 0.5:
		draw_polyline(PackedVector2Array([
			p + Vector2(w * 0.74, h * 0.10),
			p + Vector2(w * 0.62, h * 0.32),
			p + Vector2(w * 0.78, h * 0.50),
		]), Color(GridStyle.PAPER, 0.35), 2.0)


## 关着的门：墨底上两扇朱漆门板
func _draw_gate_leaves(rect: Rect2) -> void:
	var inset := rect.size.x * 0.18
	var leaf_h := rect.size.y - inset * 2.0
	var leaf_w := (rect.size.x - inset * 2.0 - 4.0) * 0.5
	draw_style_box(_gate_leaf, Rect2(
		rect.position + Vector2(inset, inset), Vector2(leaf_w, leaf_h)))
	draw_style_box(_gate_leaf, Rect2(
		rect.position + Vector2(inset + leaf_w + 4.0, inset), Vector2(leaf_w, leaf_h)))


## 开着的门：纸色通透，只留朱漆门槛 —— 墙上的一个洞
func _draw_gate_sill(rect: Rect2) -> void:
	var p := rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.70)
	draw_rect(Rect2(p, Vector2(rect.size.x * 0.60, 3.0)), GridStyle.ZHU)
