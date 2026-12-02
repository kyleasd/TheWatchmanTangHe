class_name RecruitSlot
extends Control

## 备战格一枚：与棋盘格同一张白底灰边纸片；始终垫淡米字格，有字时字压在上面，选中描朱角框。

signal pressed

const MI := preload("res://art/tile/mi_grid.png")
const SPRITE := 72.0
const POP_TIME := 0.18

var key := ""              ## Recruit.POOL 的键；"" = 空格
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var pop := 1.0:            ## 字入格时从 0 弹到 1
	set(v):
		pop = v
		queue_redraw()

var _hover := false
var _cell: StyleBoxFlat
var _hover_box: StyleBoxFlat
var _tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(UiStyle.CELL, UiStyle.CELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cell = GridStyle.apply_shadow(GridStyle.box(UiStyle.CELL_FILL, UiStyle.CELL_LINE))
	_hover_box = GridStyle.box(Color(0, 0, 0, 0), GridStyle.ZHU, 2, GridStyle.RADIUS - 2)


## delay 秒后弹入；delay < 0 不播动画（截图用）
func set_key(k: String, delay: float = 0.0) -> void:
	key = k
	selected = false
	if _tween != null:
		_tween.kill()
	if k == "" or delay < 0.0:
		pop = 1.0
		return
	pop = 0.0
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.tween_property(self, "pop", 1.0, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		_hover = what == NOTIFICATION_MOUSE_ENTER
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed.emit()
		accept_event()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_cell, rect)
	var half := Vector2(SPRITE, SPRITE) * 0.5
	draw_texture_rect(MI, Rect2(size * 0.5 - half, half * 2.0), false, Color(1, 1, 1, 0.35))
	if key != "":
		draw_set_transform(size * 0.5, 0.0, Vector2(pop, pop))
		draw_texture_rect(Recruit.glyph(key), Rect2(-half, half * 2.0), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if selected:
		GridStyle.draw_brackets(self, rect.grow(-6.0))
	elif _hover and key != "":
		draw_style_box(_hover_box, rect)
