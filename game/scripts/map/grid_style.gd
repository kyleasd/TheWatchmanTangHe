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
