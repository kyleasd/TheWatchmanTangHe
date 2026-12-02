class_name WaveBadge
extends Control

## 顶部居中波次牌：「第 3 / 12 波」。涂鸦纸皮 + 白描边字；当前波号放大，其余字压淡。

const H := 72.0
const PAD_X := 28.0
const GAP := 8.0
const SMALL := 26
const BIG := 44

var current := 0
var total := 0

var _panel: StyleBoxTexture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = UiStyle.panel()


func set_wave(cur: int, tot: int) -> void:
	current = cur
	total = tot
	update_minimum_size()
	queue_redraw()


func _get_minimum_size() -> Vector2:
	var w := 0.0
	for part in _parts():
		w += _width(part[0], part[1])
	return Vector2(w + GAP * (_parts().size() - 1) + PAD_X * 2.0, H)


func _parts() -> Array:
	var dim := Color(GridStyle.INK, 0.55)
	return [
		["第", SMALL, dim],
		[str(current), BIG, GridStyle.INK],
		["/ %d" % total, SMALL, dim],
		["波", SMALL, dim],
	]


func _draw() -> void:
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	var font := UiStyle.font()
	var asc := font.get_ascent(BIG)
	var baseline := (size.y - (asc + font.get_descent(BIG))) * 0.5 + asc
	var x := (size.x - _get_minimum_size().x) * 0.5 + PAD_X
	for part in _parts():
		var pos := Vector2(x, baseline)
		draw_string_outline(
			font, pos, part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1],
			UiStyle.OUTLINE, Color.WHITE
		)
		draw_string(font, pos, part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, part[1], part[2])
		x += _width(part[0], part[1]) + GAP


func _width(s: String, px: int) -> float:
	return UiStyle.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
