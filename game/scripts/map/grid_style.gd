class_name GridStyle
extends RefCounted

## 五色板 —— .docs/DESIGN.md §2.5，全项目只用这五个颜色（外加纯白描边）
const INK := Color("#1f1b16")
const ZHU := Color("#a4322a")
const ZHE := Color("#8a5a3b")
const DIAN := Color("#2f4858")
const PAPER := Color("#efe6d2")

## 棋盘几何（设计分辨率 1920×1080）
const PITCH := 96      ## 格距：格心到格心
const GAP := 4         ## 纸缝：相邻两格之间的留白（原 12，收紧）
const RADIUS := 10     ## 圆角半径
const EDGE := 2        ## 格口线宽

## 纸片落影：右下斜偏 + 软边扩散，让纸片「搁」在纸上
const SHADOW := Color(0, 0, 0, 0.28)
const SHADOW_SIZE := 2
const SHADOW_OFFSET := Vector2(2, 3)

## 把颜色按 t 混向纸色：t=0 是纸，t=1 是本色的满值
static func tint(c: Color, t: float) -> Color:
	return PAPER.lerp(c, t)

## 生成一枚圆角方格样式。
## anti_aliasing 关掉，圆角按整数台阶画，保住像素味。
static func box(fill: Color, line: Color = Color(0, 0, 0, 0), edge: int = EDGE, radius: int = RADIUS) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(edge)
	s.set_corner_radius_all(radius)
	s.corner_detail = 4
	s.anti_aliasing = false
	return s


## 给纸片挂上共用落影；drop 为竖直分量（按钮按下时收到 1）
static func apply_shadow(s: StyleBoxFlat, drop: float = SHADOW_OFFSET.y) -> StyleBoxFlat:
	s.shadow_color = SHADOW
	s.shadow_size = SHADOW_SIZE
	var t := drop / SHADOW_OFFSET.y
	s.shadow_offset = Vector2(SHADOW_OFFSET.x * t, drop)
	return s

## 选中角框：四角各一对朱色短臂。棋盘选中格与备战格共用。
static func draw_brackets(ci: CanvasItem, r: Rect2, arm: float = 14.0, width: float = 3.0) -> void:
	var col := ZHU
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var bl := Vector2(r.position.x, r.end.y)
	var br := r.end
	ci.draw_line(tl, tl + Vector2(arm, 0), col, width)
	ci.draw_line(tl, tl + Vector2(0, arm), col, width)
	ci.draw_line(tr, tr + Vector2(-arm, 0), col, width)
	ci.draw_line(tr, tr + Vector2(0, arm), col, width)
	ci.draw_line(bl, bl + Vector2(arm, 0), col, width)
	ci.draw_line(bl, bl + Vector2(0, -arm), col, width)
	ci.draw_line(br, br + Vector2(-arm, 0), col, width)
	ci.draw_line(br, br + Vector2(0, -arm), col, width)
