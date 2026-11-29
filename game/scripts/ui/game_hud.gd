class_name GameHud
extends Control

## 极简 HUD：顶栏资源、民心一字；底栏三页签 + 税 / 遣散。
## 全部用 draw_string 画，不摆 Label，保持 1920×1080 基准下的固定位置。

const TOP_H := 72.0
const BOTTOM_H := 96.0

var level: LevelData
var focus_text := ""

var _font: Font


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var rule := Color(GridStyle.INK, 0.20)
	draw_line(Vector2(0, TOP_H), Vector2(w, TOP_H), rule, 1.0)
	draw_line(Vector2(0, h - BOTTOM_H), Vector2(w, h - BOTTOM_H), rule, 1.0)

	# —— 顶栏：四资源 + 民 ——
	var x := 48.0
	x = _resource(x, "石", "8")
	x = _resource(x, "木", "5")
	x = _resource(x, "食", "24")
	x = _resource(x, "银", "3")
	x = _resource(x, "民", "6/8")

	# 悬停 / 选中读数（开发期用）
	if focus_text != "":
		var tw := _width(focus_text, 22)
		_text(focus_text, Vector2(w - 132 - tw, 46), 22, Color(GridStyle.INK, 0.52))

	# 民心：只给一个字
	_text("安", Vector2(w - 96, 52), 40, GridStyle.INK)

	# —— 底栏 ——
	var y := h - BOTTOM_H + 20.0
	_chip(Rect2(48, y, 132, 56), "民生", true)
	_chip(Rect2(192, y, 132, 56), "城防", false)
	_chip(Rect2(336, y, 132, 56), "兵营", false)
	_chip(Rect2(w - 336, y, 120, 56), "税·中", false)
	_chip(Rect2(w - 204, y, 156, 56), "遣散", false)

	var caption := "宁村所 · 洪武十九年 · 浙南沿海"
	if level != null:
		caption = "%s · %s" % [level.title, level.subtitle]
	var cw := _width(caption, 22)
	_text(caption, Vector2((w - cw) * 0.5, h - 30), 22, Color(GridStyle.INK, 0.50))


func _resource(x: float, label: String, value: String) -> float:
	_text(label, Vector2(x, 46), 22, Color(GridStyle.INK, 0.60))
	x += _width(label, 22) + 8.0
	_text(value, Vector2(x, 46), 32, GridStyle.INK)
	return x + _width(value, 32) + 34.0


func _chip(rect: Rect2, label: String, active: bool) -> void:
	var fill := GridStyle.INK if active else GridStyle.PAPER
	var line := GridStyle.INK if active else Color(GridStyle.INK, 0.35)
	draw_style_box(GridStyle.box(fill, line, 2, 6), rect)
	var col := GridStyle.PAPER if active else GridStyle.INK
	var tw := _width(label, 28)
	var asc := _font.get_ascent(28)
	var desc := _font.get_descent(28)
	var baseline := rect.position.y + (rect.size.y - (asc + desc)) * 0.5 + asc
	_text(label, Vector2(rect.position.x + (rect.size.x - tw) * 0.5, baseline), 28, col)


func _text(s: String, pos: Vector2, px: int, col: Color) -> void:
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _width(s: String, px: int) -> float:
	return _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
