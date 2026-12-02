extends Node2D

## 城门血条规格图（开发期）：硬边像素圆角横条，珊瑚红打底、青玉绿覆盖、白内线 + 墨外廓。
## 字兵不画血条，这条只给城门；按剩余血量排一行，校核绿条宽度与描边。
##   godot --path game --fullscreen res://scenes/hp_bar_proof.tscn -- --shot

const FRACS := [1.0, 0.75, 0.5, 0.3, 0.1, 0.0]
const SCALES := [4.0, 2.0]

var _font: SystemFont


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	queue_redraw()
	if OS.get_cmdline_user_args().has("--shot"):
		_capture.call_deferred()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), GridStyle.PAPER)
	_text("城门血条：硬边像素圆角横条（珊瑚红底 / 青玉绿盖 / 白内线 + 墨外廓）", Vector2(96, 120), 40, GridStyle.INK)
	_text("绿 = 剩余血量 / 最大血量，从左往右填 · 素材 52 × 7 · 收进格面 · 按整数倍放大 · 字兵不画血条",
		Vector2(96, 168), 22, Color(GridStyle.INK, 0.55))
	var y := 300.0
	for s in SCALES:
		var scale: float = s
		_text("× %d" % int(scale), Vector2(96, y + HpBar.SIZE.y * scale * 0.5 + 10), 30, Color(GridStyle.INK, 0.75))
		var x := 200.0
		for f in FRACS:
			HpBar.draw(self, Vector2(x, y), f, scale)
			var label := "%d%%" % roundi(float(f) * 100.0)
			_text(label, Vector2(x, y + HpBar.SIZE.y * scale + 34), 24, Color(GridStyle.INK, 0.6))
			x += HpBar.SIZE.x * scale + 28.0
		y += HpBar.SIZE.y * scale + 110.0


func _text(s: String, pos: Vector2, px: int, col: Color) -> void:
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _capture() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../.docs/preview/hp_bar_proof.png"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := img.save_png(out)
	print("[shot] %s %s err=%d" % [out, str(img.get_size()), err])
	get_tree().quit()
