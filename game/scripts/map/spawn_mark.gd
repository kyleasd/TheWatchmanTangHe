class_name SpawnMark
extends Node2D

## 敌方出生点：简单涂鸦传送阵（同心歪圆脉冲；白描边；不垫白底格）。
## 横条帧；环外扩淡出循环；摆在刷出格心，边长 ≤ 格面。

const STRIP := preload("res://art/fx/spawn_mark.png")
const FRAME_SIZE := 88
const FRAMES := 8
const FPS := 10.0

var playing := true
var _t := 0.0
var _frozen := -1  ## ≥0 时钉在这一帧（规格图用）
var draw_size := 88.0


func _ready() -> void:
	var board := get_parent().get_parent() as MapBoard
	if board != null:
		# 略小于格面，贴纸不顶格
		draw_size = minf(float(FRAME_SIZE), board.cell_size - 4.0)
	set_process(true)


func play() -> void:
	playing = true
	_frozen = -1
	_t = 0.0
	set_process(true)
	queue_redraw()


func freeze_at(frame: int) -> void:
	playing = false
	_frozen = clampi(frame, 0, FRAMES - 1)
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta
	queue_redraw()


func current_frame() -> int:
	if _frozen >= 0:
		return _frozen
	return int(floor(_t * FPS)) % FRAMES


func _draw() -> void:
	var f := current_frame()
	var half := draw_size * 0.5
	draw_texture_rect_region(
		STRIP,
		Rect2(-half, -half, draw_size, draw_size),
		Rect2(f * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE))
