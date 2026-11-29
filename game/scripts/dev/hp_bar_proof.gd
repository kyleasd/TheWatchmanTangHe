extends Node2D

## 血条规格图（开发期）：圆角横条，珊瑚红打底、青玉绿覆盖、白内线 + 墨外廓。
## 把 2 / 3 / 4 血格的各种剩余血量排在一起，校核绿条宽度与描边。
##   godot --path game --fullscreen res://scenes/hp_bar_proof.tscn -- --shot

const HP_BAR_BG := preload("res://art/ui/hp_bar_bg.png")
const HP_BAR_FILL := preload("res://art/ui/hp_bar_fill.png")
const TILE_PAPER := preload("res://art/tile/tile_paper.png")
const MI_GRID := preload("res://art/tile/mi_grid.png")
const TILE_GLYPH := preload("res://art/tile/bing_glyph.png")
const BING_WEAPON := preload("res://art/tile/bing_weapon.png")

const ROWS := [
	{"max_hp": 2, "hps": [2, 1]},
	{"max_hp": 3, "hps": [3, 2, 1]},
	{"max_hp": 4, "hps": [4, 3, 2, 1]},
]

var _font: SystemFont
var _labels: Array = []


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_build()
	if OS.get_cmdline_user_args().has("--shot"):
		_capture.call_deferred()


func _build() -> void:
	var y := 340.0
	for row in ROWS:
		var x := 420.0
		for h in row["hps"]:
			var token := UnitToken.new()
			token.setup(TILE_PAPER, MI_GRID, TILE_GLYPH, int(row["max_hp"]), int(h))
			token.weapon = "spear"
			token.weapon_texture = BING_WEAPON
			token.position = Vector2(x, y)
			add_child(token)
			_labels.append({"pos": Vector2(x, y + 78.0), "text": "%d / %d" % [int(h), int(row["max_hp"])]})
			x += 178.0
		y += 210.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), GridStyle.PAPER)
	_text("血条：圆角横条（珊瑚红底 / 青玉绿盖 / 白内线 + 墨外廓）", Vector2(96, 120), 40, GridStyle.INK)
	_text("绿 = 剩余血格 / 最大血格，从左往右填 · 60 × 9 · 外圆角 4 · 1 px 白内线 + 1 px 墨外廓 · 画在格子下部，不动米字格",
		Vector2(96, 168), 22, Color(GridStyle.INK, 0.55))
	var y := 292.0
	for row in ROWS:
		_text("%d 血格" % int(row["max_hp"]), Vector2(96, y + 52.0), 30, Color(GridStyle.INK, 0.75))
		y += 210.0
	for item in _labels:
		var tw := _font.get_string_size(item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_text(item["text"], item["pos"] - Vector2(tw * 0.5, 0), 24, Color(GridStyle.INK, 0.6))
	_draw_bar_legend(Vector2(420, 920), true, "满血（青玉绿盖满）")
	_draw_bar_legend(Vector2(760, 920), false, "空血（只剩珊瑚红底）")


func _draw_bar_legend(center: Vector2, full: bool, label: String) -> void:
	var pos := center - Vector2(60, 9)
	draw_texture_rect(HP_BAR_BG, Rect2(pos, Vector2(120, 18)), false)
	if full:
		draw_texture_rect(HP_BAR_FILL, Rect2(pos + Vector2(4, 4), Vector2(112, 10)), false)
	_text(label, center + Vector2(70, 10), 24, Color(GridStyle.INK, 0.6))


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
