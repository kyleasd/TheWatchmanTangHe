class_name HpBar
extends RefCounted

## 圆角横条血条：珊瑚红打底、青玉绿按血量从左往右盖，1 px 白内线 + 1 px 墨外廓（DESIGN §2.15）。
## 只给城门用；字兵不画血条。素材 art/ui：60 × 9 底条 + 56 × 5 覆盖条，按 scale 整数倍放大。

const BG := preload("res://art/ui/hp_bar_bg.png")
const FILL := preload("res://art/ui/hp_bar_fill.png")
const SIZE := Vector2(60.0, 9.0)
const FILL_INSET := Vector2(2.0, 2.0)
const FILL_SIZE := Vector2(56.0, 5.0)


## 在 canvas 上画一条：pos 是左上角，frac = 剩余血量 / 最大血量。
static func draw(canvas: CanvasItem, pos: Vector2, frac: float, scale: float = 1.0) -> void:
	canvas.draw_texture_rect(BG, Rect2(pos, SIZE * scale), false)
	var w := roundi(FILL_SIZE.x * clampf(frac, 0.0, 1.0))
	if w <= 0:
		return
	canvas.draw_texture_rect_region(FILL,
		Rect2(pos + FILL_INSET * scale, Vector2(w, FILL_SIZE.y) * scale),
		Rect2(Vector2.ZERO, Vector2(w, FILL_SIZE.y)))
